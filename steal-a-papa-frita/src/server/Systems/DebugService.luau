--!strict
-- STUDIO-ONLY test commands (never active in a published server). Type in chat:
--   /cash 1000000        /speed 5000000        /rebirth
--   /event Viernes|Invasion|GoldenRain|SpeedRush|SecretFry
--   /papa <id> [golden]  /world Desert (teleport to a zone)   /reset
--   /grow [seconds]      (fast-forward Papa growth)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Growth = require(game:GetService("ReplicatedStorage").Shared.Config.Growth)
local DataService = require(script.Parent.DataService)
local EventService = require(script.Parent.EventService)
local PlotService = require(script.Parent.PlotService)
local SpeedService = require(script.Parent.SpeedService)
local StateService = require(script.Parent.StateService)
local WorldService = require(script.Parent.WorldService)
local Notify = require(script.Parent.Parent.Util.Notify)

local DebugService = {}

local function handle(player: Player, message: string)
	local args = string.split(message, " ")
	local command = string.lower(args[1] or "")
	local data = DataService.get(player)
	if not data then
		return
	end
	if command == "/cash" then
		data.coins += tonumber(args[2]) or 1_000_000
	elseif command == "/speed" then
		SpeedService.addSpeed(player, tonumber(args[2]) or 1_000_000)
	elseif command == "/rebirth" then
		data.rebirths += 1
	elseif command == "/event" then
		task.spawn(EventService.trigger, args[2], true)
	elseif command == "/papa" and args[2] then
		if not PlotService.addPapa(player, args[2], args[3] == "golden", false) then
			Notify.send(player, "Could not add " .. args[2], "bad")
		end
	elseif command == "/world" and args[2] then
		WorldService.goTo(player, args[2], true)
	elseif command == "/grow" then
		-- fast-forward growth of every papa in your base
		for _, owned in data.papas do
			local before = Growth.stageIndex(owned.growth)
			owned.growth += tonumber(args[2]) or 200
			if Growth.stageIndex(owned.growth) ~= before then
				PlotService.grew(player, owned)
			end
		end
	elseif command == "/reset" then
		data.coins = 0
		data.speed = 0
		data.rebirths = 0
		data.treadmillTier = 1
		data.unlockedWorlds = { "Home" }
	else
		return
	end
	StateService.markDirty(player)
	SpeedService.applyWalkSpeed(player)
	Notify.send(player, "[DEBUG] " .. message, "info")
end

function DebugService.init(_self: any)
	if not RunService:IsStudio() then
		return
	end
	local function hook(player: Player)
		player.Chatted:Connect(function(message)
			handle(player, message)
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, player in Players:GetPlayers() do
		hook(player)
	end
	print("[DebugService] Test commands active (Studio only)")
end

return DebugService
