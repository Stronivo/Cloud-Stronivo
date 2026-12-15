--!strict
-- Rebirth: resets coins, Speed, worlds and treadmills for a permanent multiplier.
-- Papas in the base are kept.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)
local Worlds = require(Shared.Config.Worlds)

local CarryService = require(script.Parent.CarryService)
local DataService = require(script.Parent.DataService)
local MapBuilder = require(script.Parent.MapBuilder)
local SpeedService = require(script.Parent.SpeedService)
local StateService = require(script.Parent.StateService)
local Notify = require(script.Parent.Parent.Util.Notify)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)

local RebirthService = {}

local limiter = RateLimiter.new(2, 0.2)

local function rebirth(player: Player)
	if not limiter:allow(player) then
		return
	end
	local data = DataService.get(player)
	if not data then
		return
	end
	if CarryService.isCarrying(player) then
		Notify.send(player, "Drop the Papa in your base before you rebirth.", "bad")
		return
	end
	local speedNeeded, coinsNeeded = Economy.rebirthRequirement(data.rebirths)
	if data.speed < speedNeeded or data.coins < coinsNeeded then
		Notify.send(
			player,
			string.format(
				"You need %s Speed and %s",
				Format.short(speedNeeded),
				Format.coins(coinsNeeded)
			),
			"bad"
		)
		return
	end
	data.rebirths += 1
	data.coins = 0
	data.speed = 0
	data.treadmillTier = 1
	data.unlockedWorlds = { Worlds.START }
	StateService.markDirty(player)
	SpeedService.applyWalkSpeed(player)
	-- Send the player home: they may be standing in a world they no longer own.
	local plotIndex = player:GetAttribute("PlotIndex")
	local character = player.Character
	if character and type(plotIndex) == "number" then
		character:PivotTo(MapBuilder.plots[plotIndex].spawn)
	end
	Notify.all(player.DisplayName .. " rebirthed (x" .. data.rebirths .. ")", "rare")
end

function RebirthService.init(_self: any)
	Remotes.event("Rebirth").OnServerEvent:Connect(rebirth)
end

return RebirthService
