--!strict
-- Pushes ClientState snapshots to the owning client (throttled) and keeps
-- leaderstats in sync. Systems call StateService.markDirty(player) after mutating data.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Format = require(Shared.Format)
local Papas = require(Shared.Config.Papas)
local Growth = require(Shared.Config.Growth)
local Remotes = require(Shared.Remotes)
local Types = require(Shared.Types)
local Upgrades = require(Shared.Config.Upgrades)

local DataService = require(script.Parent.DataService)
local Live = require(script.Parent.Parent.Util.Live)

local FLUSH_INTERVAL = 0.25

local StateService = {}

local dirty: { [Player]: boolean } = {}

-- Base income per second (before event multipliers), including rebirth bonus.
function StateService.incomePerSecond(data: Types.PlayerData): number
	local total = 0
	for _, owned in data.papas do
		local def = Papas.get(owned.id)
		if def then
			total += def.income * (if owned.golden then Papas.GOLDEN_MULTIPLIER else 1) * Growth.stage(
				owned.growth
			).income
		end
	end
	return total * Economy.incomeMultiplier(data.rebirths)
end

local function snapshot(data: Types.PlayerData): Types.ClientState
	return {
		coins = data.coins,
		speed = data.speed,
		rebirths = data.rebirths,
		incomePerSecond = StateService.incomePerSecond(data) * Live.coinMultiplier(),
		treadmillTier = data.treadmillTier,
		unlockedWorlds = data.unlockedWorlds,
		upgrades = data.upgrades,
		index = data.index,
		indexRewards = data.indexRewards,
		slotCount = Upgrades.slotCount(data.upgrades.Slots),
		daily = data.daily,
	}
end

local function ensureLeaderstats(player: Player): Folder
	local existing = player:FindFirstChild("leaderstats")
	if existing then
		return existing :: Folder
	end
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local speed = Instance.new("StringValue")
	speed.Name = "Speed"
	speed.Parent = folder
	local coins = Instance.new("StringValue")
	coins.Name = "Cash"
	coins.Parent = folder
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = folder
	folder.Parent = player
	return folder
end

local function flush(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local stats = ensureLeaderstats(player);
	(stats:FindFirstChild("Speed") :: StringValue).Value = Format.short(data.speed);
	(stats:FindFirstChild("Cash") :: StringValue).Value = Format.short(data.coins);
	(stats:FindFirstChild("Rebirths") :: IntValue).Value = data.rebirths
	player:SetAttribute("Speed", data.speed)
	player:SetAttribute("Rebirths", data.rebirths)
	Remotes.event("StateChanged"):FireClient(player, snapshot(data))
end

function StateService.markDirty(player: Player)
	dirty[player] = true
end

-- Every player at once (e.g. when an event changes the displayed income).
function StateService.markAllDirty()
	for _, player in Players:GetPlayers() do
		dirty[player] = true
	end
end

function StateService.init(_self: any)
	DataService.ProfileLoaded:Connect(function(player)
		ensureLeaderstats(player)
		dirty[player] = true
	end)
	Players.PlayerRemoving:Connect(function(player)
		dirty[player] = nil
	end)
	Remotes.func("GetState").OnServerInvoke = function(player: Player): Types.ClientState?
		local data = DataService.get(player)
		return if data then snapshot(data) else nil
	end
end

function StateService.start(_self: any)
	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulator += dt
		if accumulator < FLUSH_INTERVAL then
			return
		end
		accumulator = 0
		for player in dirty do
			dirty[player] = nil
			flush(player)
		end
	end)
end

return StateService
