--!strict
-- Owns every loaded profile. Other systems change the table returned by
-- Profiles.get and then call Profiles.changed; only this file touches storage.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ProfileData = require(Shared.Util.ProfileData)
local Types = require(Shared.Types)
local Net = require(script.Parent.Net)

type Session = { profile: Types.Profile, closing: boolean, pushing: boolean, saving: boolean }

local Profiles = {}
local sessions: { [Player]: Session } = {}
local listeners: { (Player, Types.Profile) -> () } = {}
local closing = 0
local store: any = nil
local JOB = if game.JobId ~= "" then game.JobId else HttpService:GenerateGUID(false)

-- Studio without API access keeps profiles in memory for the playtest. A live
-- server never does this: there a failed load refuses the player instead.
local function memoryStore(): any
	local values = {}
	return {
		UpdateAsync = function(_, key, transform)
			local result = transform(ProfileData.copy(values[key]))
			if result ~= nil then
				values[key] = ProfileData.copy(result)
			end
			return result
		end,
	}
end

local function openStore()
	if not RunService:IsStudio() then
		store = DataStoreService:GetDataStore(Config.Data.StoreName)
		return
	end
	local ok, result = pcall(function()
		local real = DataStoreService:GetDataStore(Config.Data.StoreName .. "_studio")
		real:GetAsync("probe")
		return real
	end)
	store = if ok then result else memoryStore()
	workspace:SetAttribute("SaveMode", if ok then "Studio" else "Memory")
	if not ok then
		print("[Profiles] No DataStore access in this Studio session: progress lasts for this playtest only")
	end
end

local function key(player: Player): string
	return "u_" .. player.UserId
end

local function load(player: Player): (Types.Profile?, string)
	local pause, reason = 2, "failed"
	for attempt = 1, Config.Data.LoadAttempts do
		local record: any
		local ok, err = pcall(function()
			store:UpdateAsync(key(player), function(stored)
				record, reason = ProfileData.claim(stored, JOB, os.time(), Config.Data.LockStaleSeconds)
				return record
			end)
		end)
		if ok and record then
			return record.data, "ok"
		elseif not ok then
			reason = "failed"
			warn(`[Profiles] load {attempt} for {player.UserId} failed: {err}`)
		elseif reason == "unreadable" then
			break
		end
		if player.Parent ~= Players or attempt == Config.Data.LoadAttempts then
			break
		end
		task.wait(pause)
		pause = math.min(pause * 2, 16)
	end
	return nil, reason
end

local function write(userKey: string, profile: Types.Profile, release: boolean): string
	local snapshot = ProfileData.copy(profile)
	local pause = 1
	for attempt = 1, 4 do
		local kept = false
		local ok, err = pcall(function()
			store:UpdateAsync(userKey, function(stored)
				local record = ProfileData.commit(stored, snapshot, JOB, os.time(), release)
				kept = record ~= nil
				return record
			end)
		end)
		if ok then
			return if kept then "saved" else "lost"
		end
		warn(`[Profiles] save {attempt} of {userKey} failed: {err}`)
		task.wait(pause)
		pause *= 2
	end
	return "failed"
end

function Profiles.get(player: Player): Types.Profile?
	local session = sessions[player]
	return if session and not session.closing then session.profile else nil
end

function Profiles.onLoaded(listener: (Player, Types.Profile) -> ())
	table.insert(listeners, listener)
end

-- Sends the profile to its owner, once per frame at most.
function Profiles.changed(player: Player)
	local session = sessions[player]
	if not session or session.pushing or session.closing then
		return
	end
	session.pushing = true
	task.defer(function()
		session.pushing = false
		if player.Parent == Players then
			Net.fire(player, "State", session.profile)
		end
	end)
end

function Profiles.save(player: Player): string
	local session = sessions[player]
	if not session or session.closing or session.saving then
		return "busy"
	end
	session.saving = true
	player:SetAttribute("SaveStatus", "Saving")
	local result = write(key(player), session.profile, false)
	session.saving = false
	player:SetAttribute("SaveStatus", if result == "saved" then "Saved" else "Error")
	if result == "lost" and not session.closing then
		-- Another server owns this profile now, so nothing here may be kept.
		session.closing = true
		sessions[player] = nil
		player:Kick("Your journey was opened on another server. Please rejoin.")
	end
	return result
end

local function close(player: Player)
	local session = sessions[player]
	if not session or session.closing then
		return
	end
	session.closing = true
	closing += 1
	local result = write(key(player), session.profile, true)
	sessions[player] = nil
	closing -= 1
	if result ~= "saved" then
		warn(`[Profiles] final save for {player.UserId}: {result}`)
	end
end

local function open(player: Player)
	player:SetAttribute("SaveStatus", "Loading")
	local profile, reason = load(player)
	if not profile then
		player:Kick(
			if reason == "locked"
				then "Your last journey is still being saved. Please rejoin in a moment."
				else "Your journey could not be loaded, so nothing was changed. Please rejoin."
		)
		return
	end
	local session: Session = { profile = profile, closing = false, pushing = false, saving = false }
	sessions[player] = session
	if player.Parent ~= Players then
		close(player)
		return
	end
	player:SetAttribute("SaveStatus", "Saved")
	for _, listener in listeners do
		task.spawn(listener, player, profile)
	end
	Profiles.changed(player)

	-- Joining at different moments keeps the autosaves apart.
	while task.wait(Config.Data.AutosaveSeconds) and sessions[player] == session do
		Profiles.save(player)
	end
end

-- Saves and lets go, so that another server can open the profile at once.
function Profiles.release(player: Player)
	close(player)
end

function Profiles.reopen(player: Player)
	if player.Parent == Players and not sessions[player] then
		task.spawn(open, player)
	end
end

function Profiles.init()
	Players.PlayerRemoving:Connect(close)
	game:BindToClose(function()
		for player in table.clone(sessions) do
			task.spawn(close, player)
		end
		local limit = os.clock() + 25
		while closing > 0 and os.clock() < limit do
			task.wait()
		end
	end)
end

function Profiles.start()
	openStore()
	Players.PlayerAdded:Connect(open)
	for _, player in Players:GetPlayers() do
		task.spawn(open, player)
	end
end

return Profiles
