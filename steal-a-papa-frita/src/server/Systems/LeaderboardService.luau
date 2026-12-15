--!strict
-- Global leaderboards (OrderedDataStore), refreshed every LEADERBOARD_REFRESH seconds
-- and drawn on the three hub boards. Falls back to current-server players when
-- DataStores are unavailable (e.g. Studio without API access).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local MapBuilder = require(script.Parent.MapBuilder)

type Entry = { name: string, value: number }

local KINDS = { "Speed", "Coins", "Rebirths" }
local SHOWN = 10
local MAX_SAFE = 2 ^ 53

local LeaderboardService = {}

local stores: { [string]: OrderedDataStore } = {}
local cache: { [string]: { Entry } } = { Speed = {}, Coins = {}, Rebirths = {} }
local names: { [number]: string } = {}

local function valueFor(kind: string, data: any): number
	local raw = if kind == "Speed"
		then data.speed
		elseif kind == "Coins" then data.coins
		else data.rebirths
	return math.clamp(math.floor(raw), 0, MAX_SAFE)
end

local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local ok, result = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	local name = if ok and type(result) == "string" then result else "#" .. userId
	names[userId] = name
	return name
end

local function localFallback(kind: string): { Entry }
	local entries: { Entry } = {}
	for player, data in DataService.loadedPlayers() do
		table.insert(entries, { name = player.DisplayName, value = valueFor(kind, data) })
	end
	table.sort(entries, function(a: Entry, b: Entry)
		return a.value > b.value
	end)
	return entries
end

local function draw(kind: string)
	local frame = MapBuilder.boards[kind]
	if not frame then
		return
	end
	for _, child in frame:GetChildren() do
		if child.Name == "Row" then
			child:Destroy()
		end
	end
	for i = 1, math.min(SHOWN, #cache[kind]) do
		local entry = cache[kind][i]
		local row = Instance.new("TextLabel")
		row.Name = "Row"
		row.Size = UDim2.fromScale(0.94, 0.08)
		row.Position = UDim2.fromScale(0.03, 0.13 + (i - 1) * 0.087)
		row.BackgroundTransparency = if i % 2 == 0 then 1 else 0.85
		row.BackgroundColor3 = Color3.fromRGB(255, 194, 26)
		row.Font = Enum.Font.FredokaOne
		row.TextScaled = true
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextColor3 = if i == 1
			then Color3.fromRGB(200, 140, 0)
			elseif i <= 3 then Color3.fromRGB(226, 50, 31)
			else Color3.fromRGB(58, 34, 22)
		local shown = if kind == "Coins"
			then Format.coins(entry.value)
			else Format.short(entry.value)
		row.Text = string.format(" %d. %s — %s", i, entry.name, shown)
		row.Parent = frame
	end
end

local function refresh()
	for _, kind in KINDS do
		local store = stores[kind]
		local entries: { Entry }? = nil
		if store then
			for player, data in DataService.loadedPlayers() do
				if DataService.isPersistent(player) then
					local value = valueFor(kind, data)
					pcall(function()
						store:SetAsync(tostring(player.UserId), value)
					end)
				end
			end
			local ok, pages = pcall(function()
				return store:GetSortedAsync(false, SHOWN)
			end)
			if ok and pages then
				local list: { Entry } = {}
				for _, item in (pages :: DataStorePages):GetCurrentPage() do
					local userId = tonumber(item.key)
					if userId then
						table.insert(list, { name = nameOf(userId), value = item.value })
					end
				end
				if #list > 0 then
					entries = list
				end
			end
		end
		cache[kind] = entries or localFallback(kind)
		draw(kind)
	end
end

function LeaderboardService.init(_self: any)
	for _, kind in KINDS do
		local ok, store = pcall(function()
			return DataStoreService:GetOrderedDataStore("PapaFritaLB_" .. kind)
		end)
		if ok then
			stores[kind] = store
		end
	end
	Remotes.func("GetLeaderboards").OnServerInvoke = function()
		return cache
	end
end

function LeaderboardService.start(_self: any)
	task.spawn(function()
		task.wait(10)
		while true do
			local ok, err = pcall(refresh)
			if not ok then
				warn("[LeaderboardService] " .. tostring(err))
			end
			task.wait(Economy.LEADERBOARD_REFRESH)
		end
	end)
end

return LeaderboardService
