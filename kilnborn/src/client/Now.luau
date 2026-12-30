--!strict
-- What the sky is doing at this moment, as the shared clock tells it. The main
-- menu holds its own still morning.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Sky = require(Shared.Util.Sky)

local Now = {
	still = true, -- the menu is up
	hour = Config.Sky.FirstHour,
	night = 0, -- 0 by day, 1 in the dark
	weather = Sky.Kinds.clear :: Sky.Weather,
	eruption = 0,
	since = 0, -- seconds into the eruption
	number = 0, -- of the eruption
}

function Now.read()
	local epoch, seed = workspace:GetAttribute("SkyEpoch"), workspace:GetAttribute("SkySeed")
	if Now.still or not (epoch and seed) then
		Now.hour, Now.weather = Config.Sky.FirstHour, Sky.Kinds.clear
		Now.night, Now.eruption = 0, 0
		return
	end
	local t = workspace:GetServerTimeNow() - epoch
	Now.hour, Now.weather = Sky.hour(t), Sky.weather(t, seed)
	Now.eruption, Now.number, Now.since = Sky.eruption(t, seed)
	local dark = math.abs(Now.hour - 12) -- 6 at sunrise and sunset
	Now.night = math.clamp((dark - 5.7) / 1.2, 0, 1)
end

return Now
