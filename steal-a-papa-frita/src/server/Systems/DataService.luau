--!strict
-- Player data persistence: session locking, retry with backoff, UpdateAsync only,
-- staggered autosave, PlayerRemoving + BindToClose flush, schema migrations.
--
-- Gameplay code never touches DataStores. It reads/mutates DataService.get(player)
-- and listens to ProfileLoaded / ProfileReleasing.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Papas = require(Shared.Config.Papas)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Upgrades = require(Shared.Config.Upgrades)
local Worlds = require(Shared.Config.Worlds)

type PlayerData = Types.PlayerData

local STORE_NAME = "PapaFritaData_v1"
local CURRENT_VERSION = 1
local AUTOSAVE_INTERVAL = 60
local LOCK_STALE_SECONDS = AUTOSAVE_INTERVAL * 3
local LOAD_LOCK_RETRIES = 5
local LOAD_LOCK_WAIT = 3
local CALL_ATTEMPTS = 5
local SHUTDOWN_TIMEOUT = 25

type Record = {
	data: any,
	lock: { jobId: string, time: number }?,
}

type Profile = {
	data: PlayerData,
	persistent: boolean, -- false = Studio without API access; never saved
	saving: boolean,
	released: boolean,
}

local DataService = {
	ProfileLoaded = Signal.new() :: Signal.Signal<Player, PlayerData>,
	ProfileReleasing = Signal.new() :: Signal.Signal<Player, PlayerData>,
}

local profiles: { [Player]: Profile } = {}
local store: DataStore? = nil
local jobId = if game.JobId ~= "" then game.JobId else "studio-" .. HttpService:GenerateGUID(false)

local function defaultData(): PlayerData
	return {
		version = CURRENT_VERSION,
		coins = 0,
		speed = 0,
		rebirths = 0,
		treadmillTier = 1,
		unlockedWorlds = { Worlds.START },
		papas = {},
		upgrades = {
			Slots = 0,
			LockDuration = 0,
			CollectMultiplier = 0,
			OfflineEarnings = 0,
		},
		index = {},
		indexRewards = {},
		daily = { streak = 0, lastClaim = 0 },
		baseColor = 1,
		lastOnline = os.time(),
		totalStolen = 0,
		totalEarned = 0,
	}
end

-- Migrations: MIGRATIONS[v] turns version v data into version v + 1.
local MIGRATIONS: { [number]: (any) -> any } = {}

-- Fill in any keys missing from stored data with defaults (deep, tables only).
local function reconcile(target: any, template: any)
	for key, value in template do
		if target[key] == nil then
			target[key] = if type(value) == "table" then table.clone(value) else value
		elseif type(value) == "table" and type(target[key]) == "table" and #value == 0 then
			reconcile(target[key], value)
		end
	end
end

local function migrate(data: any): PlayerData
	if type(data.version) ~= "number" then
		data.version = CURRENT_VERSION
	end
	while data.version < CURRENT_VERSION do
		local step = MIGRATIONS[data.version]
		if not step then
			error(`missing migration from v{data.version}`)
		end
		data = step(data)
		data.version += 1
	end
	reconcile(data, defaultData())
	-- Clamp anything that config changes could have made invalid.
	local maxSlots = Upgrades.slotCount(data.upgrades.Slots)
	for i = #data.papas, 1, -1 do
		local papa = data.papas[i]
		if
			type(papa) ~= "table"
			or type(papa.slot) ~= "number"
			or papa.slot > maxSlots
			or not Papas.get(papa.id) -- characters removed from the roster
		then
			table.remove(data.papas, i)
		elseif type(papa.growth) ~= "number" then
			papa.growth = 0
		end
	end
	return data :: PlayerData
end

-- Errors that retrying can never fix (unpublished place / Studio API access off).
local function isApiAccessError(err: any): boolean
	local text = tostring(err)
	return text:find("StudioAccessToApisNotAllowed") ~= nil
		or text:find("API Services") ~= nil
		or text:find("403") ~= nil
		or text:find("publish") ~= nil
end

-- pcall + exponential backoff. Returns ok, result/error.
local function withRetry(label: string, fn: () -> ...any): (boolean, any)
	local delaySeconds = 1
	local lastError: any = nil
	for attempt = 1, CALL_ATTEMPTS do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastError = result
		warn(`[DataService] {label} attempt {attempt}/{CALL_ATTEMPTS} failed: {result}`)
		if isApiAccessError(result) then
			break
		end
		if attempt < CALL_ATTEMPTS then
			task.wait(delaySeconds)
			delaySeconds = math.min(delaySeconds * 2, 16)
		end
	end
	return false, lastError
end

local function keyFor(player: Player): string
	return "u_" .. player.UserId
end

type LoadResult = "ok" | "locked" | "error"

-- Claim the session lock and read data in one atomic UpdateAsync.
local function claim(player: Player): (LoadResult, PlayerData?, any)
	local activeStore = store :: DataStore
	local outcome: LoadResult = "error"
	local loaded: PlayerData? = nil

	local ok, err = withRetry("cargar " .. player.Name, function()
		activeStore:UpdateAsync(keyFor(player), function(old: Record?)
			local record: Record = if type(old) == "table" then old else { data = nil }
			local lock = record.lock
			local now = os.time()
			if lock and lock.jobId ~= jobId and now - lock.time < LOCK_STALE_SECONDS then
				outcome = "locked"
				return nil -- abort write
			end
			local data = if type(record.data) == "table"
				then migrate(record.data)
				else defaultData()
			record.data = data
			record.lock = { jobId = jobId, time = now }
			outcome = "ok"
			loaded = data
			return record
		end)
	end)

	if not ok then
		return "error", nil, err
	end
	return outcome, loaded, nil
end

local function save(player: Player, profile: Profile, release: boolean): boolean
	if not profile.persistent or not store then
		return true
	end
	profile.data.lastOnline = os.time()
	local activeStore = store :: DataStore
	-- Serialize now; never yield inside the transform.
	local snapshot = HttpService:JSONDecode(HttpService:JSONEncode(profile.data))
	-- A wild baby that has not reached the base yet is not earned: leaving, crashing
	-- or autosaving mid-run must never store it (no free or duplicated Papas).
	if type(snapshot.papas) == "table" then
		local kept = {}
		for _, owned in snapshot.papas do
			if not owned.unconfirmed then
				table.insert(kept, owned)
			end
		end
		snapshot.papas = kept
	end
	local ok = withRetry((if release then "liberar " else "guardar ") .. player.Name, function()
		activeStore:UpdateAsync(keyFor(player), function(old: Record?)
			local record: Record = if type(old) == "table" then old else { data = nil }
			local lock = record.lock
			if lock and lock.jobId ~= jobId then
				-- Another server took over (our lock went stale). Never overwrite its data.
				return nil
			end
			record.data = snapshot
			record.lock = if release then nil else { jobId = jobId, time = os.time() }
			return record
		end)
	end)
	return ok
end

local function onPlayerAdded(player: Player)
	local data: PlayerData? = nil
	local persistent = true

	if store then
		for attempt = 1, LOAD_LOCK_RETRIES do
			local result, loaded, err = claim(player)
			if result == "ok" then
				data = loaded
				break
			elseif result == "locked" then
				if attempt < LOAD_LOCK_RETRIES then
					task.wait(LOAD_LOCK_WAIT)
				end
			else
				if RunService:IsStudio() and isApiAccessError(err) then
					warn(
						"[DataService] No DataStore access in Studio. Using temporary data (not saved). "
							.. "Turn on Game Settings > Security > Enable Studio Access to API Services."
					)
					data = defaultData()
					persistent = false
				end
				break
			end
			if not player.Parent then
				return
			end
		end
	else
		data = defaultData()
		persistent = false
	end

	if not player.Parent then
		-- Left while loading: release the lock we may have taken.
		if data and persistent then
			save(player, { data = data, persistent = true, saving = false, released = false }, true)
		end
		return
	end

	if not data then
		-- Never let a player play on a default profile over real data.
		player:Kick(
			"We couldn't load your data (it may still be saving on another server). Please rejoin in a moment!"
		)
		return
	end

	local profile: Profile =
		{ data = data, persistent = persistent, saving = false, released = false }
	profiles[player] = profile
	DataService.ProfileLoaded:Fire(player, data)

	-- Staggered autosave
	task.spawn(function()
		task.wait(player.UserId % AUTOSAVE_INTERVAL)
		while profiles[player] == profile and not profile.released do
			if not profile.saving then
				profile.saving = true
				save(player, profile, false)
				profile.saving = false
			end
			task.wait(AUTOSAVE_INTERVAL)
		end
	end)
end

local function release(player: Player)
	local profile = profiles[player]
	if not profile or profile.released then
		return
	end
	profile.released = true
	DataService.ProfileReleasing:Fire(player, profile.data)
	-- Let ProfileReleasing handlers (synchronous via task.spawn) run first.
	task.wait()
	save(player, profile, true)
	profiles[player] = nil
end

function DataService.get(player: Player): PlayerData?
	local profile = profiles[player]
	if profile and not profile.released then
		return profile.data
	end
	return nil
end

function DataService.isPersistent(player: Player): boolean
	local profile = profiles[player]
	return profile ~= nil and profile.persistent
end

function DataService.loadedPlayers(): { [Player]: PlayerData }
	local result = {}
	for player, profile in profiles do
		if not profile.released then
			result[player] = profile.data
		end
	end
	return result
end

function DataService.init(_self: any)
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn(`[DataService] DataStore unavailable: {result}`)
	end
end

function DataService.start(_self: any)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(release)

	game:BindToClose(function()
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				release(player)
				pending -= 1
			end)
		end
		local deadline = os.clock() + SHUTDOWN_TIMEOUT
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
