--!strict
-- The light of the hour and of the weather: sun and moon, haze, clouds, colour.
-- Each hour below is a whole look; the hours between are blends of two.
local Lighting = game:GetService("Lighting")

local Now = require(script.Parent.Parent.Now)

local Heavens = { flash = 0 } -- lightning, 0 to 1; Weather sets it
local STEP = 1 / 15

type Look = {
	hour: number,
	brightness: number,
	ambient: Color3,
	outdoor: Color3,
	exposure: number,
	warmth: Color3, -- on what the sun touches
	density: number,
	haze: number,
	glare: number,
	air: Color3,
	decay: Color3,
	cloud: Color3,
	tint: Color3,
	saturation: number,
	bloom: number,
}

local rgb = Color3.fromRGB
local function night(hour: number): Look
	return {
		hour = hour,
		brightness = 3.2,
		ambient = rgb(62, 74, 106),
		outdoor = rgb(122, 142, 190),
		exposure = 0.6,
		warmth = rgb(0, 8, 26),
		density = 0.3,
		haze = 0.7,
		glare = 0,
		air = rgb(54, 70, 108),
		decay = rgb(16, 22, 44),
		cloud = rgb(92, 106, 146),
		tint = rgb(226, 236, 255),
		saturation = 0.04,
		bloom = 0.95,
	}
end
local function day(hour: number): Look
	return {
		hour = hour,
		brightness = 3.1,
		ambient = rgb(60, 64, 62),
		outdoor = rgb(118, 122, 118),
		exposure = 0.15,
		warmth = rgb(40, 24, 6),
		density = 0.33,
		haze = 2.1,
		glare = 0.5,
		air = rgb(206, 204, 190),
		decay = rgb(120, 112, 98),
		cloud = rgb(250, 244, 234),
		tint = rgb(255, 250, 238),
		saturation = -0.05,
		bloom = 0.55,
	}
end
local LOOKS: { Look } = {
	night(0),
	night(4.7),
	{
		hour = 5.8,
		brightness = 1.6,
		ambient = rgb(56, 54, 74),
		outdoor = rgb(118, 110, 136),
		exposure = 0.3,
		warmth = rgb(44, 14, 10),
		density = 0.36,
		haze = 1.7,
		glare = 0.2,
		air = rgb(190, 150, 152),
		decay = rgb(96, 62, 82),
		cloud = rgb(236, 178, 164),
		tint = rgb(255, 238, 236),
		saturation = 0.03,
		bloom = 0.7,
	},
	{
		hour = 6.7,
		brightness = 2.7,
		ambient = rgb(56, 54, 56),
		outdoor = rgb(114, 108, 108),
		exposure = 0.2,
		warmth = rgb(66, 32, 6),
		density = 0.36,
		haze = 2.2,
		glare = 0.7,
		air = rgb(226, 196, 162),
		decay = rgb(140, 100, 78),
		cloud = rgb(255, 226, 196),
		tint = rgb(255, 246, 228),
		saturation = 0,
		bloom = 0.62,
	},
	day(8.3),
	day(16),
	{
		hour = 17.4,
		brightness = 2.8,
		ambient = rgb(58, 54, 54),
		outdoor = rgb(116, 104, 100),
		exposure = 0.18,
		warmth = rgb(78, 34, 4),
		density = 0.35,
		haze = 2.2,
		glare = 0.9,
		air = rgb(230, 184, 136),
		decay = rgb(152, 92, 62),
		cloud = rgb(255, 214, 172),
		tint = rgb(255, 242, 220),
		saturation = 0.02,
		bloom = 0.65,
	},
	{
		hour = 18.4,
		brightness = 1.5,
		ambient = rgb(58, 52, 70),
		outdoor = rgb(120, 106, 126),
		exposure = 0.3,
		warmth = rgb(60, 16, 6),
		density = 0.35,
		haze = 1.6,
		glare = 0.3,
		air = rgb(204, 124, 108),
		decay = rgb(104, 54, 76),
		cloud = rgb(240, 156, 134),
		tint = rgb(255, 234, 226),
		saturation = 0.05,
		bloom = 0.75,
	},
	night(19.5),
	night(24),
}

local function blend(a: any, b: any, mix: number): any
	return if type(a) == "number" then a + (b - a) * mix else a:Lerp(b, mix)
end

local function lookAt(hour: number): Look
	local i = 1
	while i < #LOOKS - 1 and LOOKS[i + 1].hour <= hour do
		i += 1
	end
	local from, to = LOOKS[i], LOOKS[i + 1]
	local mix = math.clamp((hour - from.hour) / (to.hour - from.hour), 0, 1)
	local out = {} :: any
	for key, value in from :: any do
		out[key] = blend(value, (to :: any)[key], mix)
	end
	return out
end

local function grey(color: Color3): Color3
	local v = color.R * 0.3 + color.G * 0.55 + color.B * 0.15
	return Color3.new(v * 0.96, v, v * 1.05)
end

function Heavens.start()
	local air = Lighting:WaitForChild("Atmosphere") :: Atmosphere
	local grade = Lighting:WaitForChild("Grade") :: ColorCorrectionEffect
	local bloom = Lighting:WaitForChild("Bloom") :: BloomEffect
	local rays = Lighting:WaitForChild("Rays") :: SunRaysEffect
	local clouds = workspace.Terrain:WaitForChild("Clouds") :: Clouds
	while true do
		Now.read()
		local w, look = Now.weather, lookAt(Now.hour)
		local gloom = math.max(w.rain, w.mist * 0.45, (w.cloud - 0.8) * 1.5) -- how much sun is lost
		local ash = Now.eruption * 0.35
		local dim = 1 - gloom * 0.62 - ash * 0.5
		Lighting.ClockTime = Now.hour
		Lighting.Brightness = look.brightness * dim + Heavens.flash * 5
		Lighting.Ambient = look.ambient:Lerp(rgb(170, 184, 220), Heavens.flash * 0.6)
		Lighting.OutdoorAmbient = look.outdoor
			:Lerp(grey(look.outdoor), gloom * 0.8)
			:Lerp(rgb(200, 212, 245), Heavens.flash * 0.8)
			:Lerp(rgb(170, 84, 50), Now.eruption * 0.4)
		Lighting.ExposureCompensation = look.exposure + gloom * 0.12 * Now.night
		Lighting.ColorShift_Top = look.warmth:Lerp(rgb(0, 0, 0), gloom)
		Lighting.EnvironmentDiffuseScale = 1 - 0.35 * Now.night
		air.Density = math.min(0.62, look.density + w.rain * 0.1 + w.mist * 0.17 + ash * 0.1)
		air.Haze = look.haze + (w.mist * 1.6 + w.rain * 0.9) * (1 - Now.night * 0.55)
		air.Glare = look.glare * (1 - gloom)
		air.Color = look.air:Lerp(grey(look.air), gloom * 0.85):Lerp(rgb(150, 84, 62), ash * 0.6)
		air.Decay = look.decay:Lerp(grey(look.decay), gloom * 0.85):Lerp(rgb(110, 46, 30), ash * 0.6)
		clouds.Cover = 0.4 + w.cloud * 0.44
		clouds.Density = 0.3 + w.cloud * 0.5
		clouds.Color = look.cloud:Lerp(rgb(98, 104, 116), gloom * 0.75 * (1 - Now.night * 0.6))
		grade.TintColor = look.tint:Lerp(rgb(232, 240, 250), gloom * 0.6)
		grade.Saturation = look.saturation - gloom * 0.12
		bloom.Intensity = look.bloom
		rays.Intensity = 0.2 * (1 - gloom) * (1 - Now.night)
		local blow = 4 + w.wind * 22
		workspace.GlobalWind = Vector3.new(blow, 0, blow * 0.45)
		task.wait(STEP)
	end
end

return Heavens
