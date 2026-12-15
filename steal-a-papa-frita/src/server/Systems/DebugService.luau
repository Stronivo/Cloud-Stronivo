--!strict
-- STUDIO-ONLY test commands (never active in a published server). Type in chat:
--   /monedas 1000000     /velocidad 5000000    /renacer
--   /evento Viernes|Invasion|GoldenRain|SpeedRush|SecretFry
--   /papa <id> [dorada]  /mundo Desert          /reset

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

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
	if command == "/monedas" then
		data.coins += tonumber(args[2]) or 1_000_000
	elseif command == "/velocidad" then
		SpeedService.addSpeed(player, tonumber(args[2]) or 1_000_000)
	elseif command == "/renacer" then
		data.rebirths += 1
	elseif command == "/evento" then
		task.spawn(EventService.trigger, args[2], true)
	elseif command == "/papa" and args[2] then
		if not PlotService.addPapa(player, args[2], args[3] == "dorada", false) then
			Notify.send(player, "No se pudo añadir " .. args[2], "bad")
		end
	elseif command == "/mundo" and args[2] then
		WorldService.goTo(player, args[2])
	elseif command == "/reset" then
		data.coins = 0
		data.speed = 0
		data.rebirths = 0
		data.treadmillTier = 1
		data.unlockedWorlds = { "City" }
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
	print("[DebugService] Comandos de prueba activos (solo Studio)")
end

return DebugService
