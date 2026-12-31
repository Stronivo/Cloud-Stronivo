--!strict
-- What the sky is doing at this moment, as the shared clock tells it. The main
-- menu, the Waiting Yard and parts of the story hold a sky of their own.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Sky = require(Shared.Util.Sky)

export type Scene = { hour: number, weather: Sky.Weather }

local Now = {
	still = true, -- the menu is up
	hour = Config.Sky.FirstHour,
	night = 0, -- 0 by day, 1 in the dark
	weather = Sky.Kinds.clear :: Sky.Weather,
	eruption = 0,
	since = 0, -- seconds into the eruption
	number = 0, -- of the eruption
	rush = 0, -- how fast this player flies, 0 to 1
	Yard = { hour = 17.3, weather = Sky.Kinds.clear } :: Scene,
}
local scene: Scene? = nil
local share, goal, pace, last = 0, 0, 1, os.clock() -- how much of the scene is shown

function Now.inYard(): boolean
	return Players.LocalPlayer:GetAttribute("Where") == "lobby"
end

-- Fades to a sky of its own, or back to the shared one.
function Now.show(new: Scene?, seconds: number)
	if new then
		scene, goal = new, 1
	else
		goal = 0
	end
	pace = 1 / math.max(seconds, 0.01)
end

function Now.read()
	local dt = os.clock() - last
	last = os.clock()
	share += math.clamp(goal - share, -dt * pace, dt * pace)
	local epoch, seed = workspace:GetAttribute("SkyEpoch"), workspace:GetAttribute("SkySeed")
	local own: Scene? = if Now.inYard() or (Now.still and workspace:GetAttribute("Place") == "lobby")
		then Now.Yard
		else nil
	if own or Now.still or not (epoch and seed) then
		Now.hour = if own then own.hour else Config.Sky.FirstHour
		Now.weather, Now.eruption = Sky.Kinds.clear, 0
	else
		local t = workspace:GetServerTimeNow() - epoch
		Now.hour, Now.weather = Sky.hour(t), Sky.weather(t, seed)
		Now.eruption, Now.number, Now.since = Sky.eruption(t, seed)
		if scene and share > 0 then
			local mix = share * share * (3 - 2 * share)
			local way = (scene.hour - Now.hour + 12) % 24 - 12 -- the short way round the clock
			Now.hour = (Now.hour + way * mix) % 24
			local weather = {} :: any
			for key, value in Now.weather :: any do
				weather[key] = value + ((scene.weather :: any)[key] - value) * mix
			end
			Now.weather = weather
			Now.eruption *= 1 - mix
		end
	end
	local dark = math.abs(Now.hour - 12) -- 6 at sunrise and sunset
	Now.night = math.clamp((dark - 5.7) / 1.2, 0, 1)
end

return Now
