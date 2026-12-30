--!strict
-- The hour, the weather and the eruptions, all worked out from one number: the
-- seconds since the server raised the island. Server and clients ask the same
-- questions and get the same answers, so nothing has to be sent.
local Config = require("../Config")

local C = Config.Sky
local Sky = {}

export type Weather = { rain: number, mist: number, storm: number, cloud: number, wind: number }

local KINDS: { [string]: Weather } = {
	clear = { rain = 0, mist = 0, storm = 0, cloud = 0.5, wind = 0.25 },
	cloudy = { rain = 0, mist = 0.1, storm = 0, cloud = 0.8, wind = 0.45 },
	mist = { rain = 0, mist = 1, storm = 0, cloud = 0.72, wind = 0.1 },
	rain = { rain = 0.65, mist = 0.3, storm = 0, cloud = 0.95, wind = 0.5 },
	storm = { rain = 1, mist = 0.35, storm = 1, cloud = 1, wind = 1 },
}
Sky.Kinds = KINDS
local CHANCES = { { "clear", 0.4 }, { "cloudy", 0.2 }, { "mist", 0.12 }, { "rain", 0.17 }, { "storm", 0.11 } }

-- 0 to 1, the same for the same pair every time
local function roll(n: number, salt: number): number
	local h = bit32.bxor((n * 374761 + salt * 668265 + 1274126) % 4294967296, 0x5bd1e995)
	h = bit32.bxor(h, bit32.rshift(h, 15))
	h = (h * 48271) % 4294967296
	h = bit32.bxor(h, bit32.rshift(h, 13))
	h = (h * 69621) % 4294967296
	return bit32.bxor(h, bit32.rshift(h, 16)) / 4294967296
end
Sky.roll = roll

-- Nights pass faster than days. `t` counts from the first morning.
local DAYLIGHT = C.Dusk - C.Dawn
local DAY_SECONDS = C.DayLength * (1 - C.NightShare)
local START = (C.FirstHour - C.Dawn) / DAYLIGHT * DAY_SECONDS
function Sky.hour(t: number): number
	local into = (t + START) % C.DayLength
	if into < DAY_SECONDS then
		return C.Dawn + into / DAY_SECONDS * DAYLIGHT
	end
	return (C.Dusk + (into - DAY_SECONDS) / (C.DayLength - DAY_SECONDS) * (24 - DAYLIGHT)) % 24
end

function Sky.isNight(t: number): boolean
	local hour = Sky.hour(t)
	return hour >= C.Dusk or hour < C.Dawn
end

-- The first stretch is always clear, and rain never falls twice as long.
function Sky.kindAt(slot: number, seed: number): string
	if slot <= 0 then
		return "clear"
	end
	local r = roll(slot, seed)
	for _, chance in CHANCES do
		r -= chance[2] :: number
		if r < 0 then
			local kind = chance[1] :: string
			local wet = KINDS[kind].rain > 0
			if wet and slot > 1 and KINDS[Sky.kindAt(slot - 1, seed)].rain > 0 then
				return "cloudy"
			end
			return kind
		end
	end
	return "clear"
end

function Sky.weather(t: number, seed: number): (Weather, string)
	local slot = math.max(0, t // C.WeatherLength)
	local kind = Sky.kindAt(slot, seed)
	local now, soon = KINDS[kind], KINDS[Sky.kindAt(slot + 1, seed)]
	local mix = math.clamp((t % C.WeatherLength - C.WeatherLength + C.WeatherBlend) / C.WeatherBlend, 0, 1)
	mix = mix * mix * (3 - 2 * mix)
	local out = {} :: any
	for key, value in now :: any do
		out[key] = value + ((soon :: any)[key] - value) * mix
	end
	return out, kind
end

-- How hard the volcano blows (0 to 1), the number of this eruption, and the
-- seconds since its first tremor.
function Sky.eruption(t: number, seed: number): (number, number, number)
	local number = t // C.EruptionEvery
	if number < 0 then
		return 0, 0, 0
	end
	local slack = C.EruptionEvery - C.EruptionFirst - C.EruptionLength
	local since = t % C.EruptionEvery - C.EruptionFirst - roll(number, seed + 77) * slack
	if since < 0 or since > C.EruptionLength then
		return 0, number, since
	end
	-- a rumble first, then the blast, then a long fall
	local power = if since < C.Tremor
		then 0.12 * since / C.Tremor
		else math.min(1, 0.12 + (since - C.Tremor) * 0.9) * math.min(1, (C.EruptionLength - since) / 12)
	return power, number, since
end

return Sky
