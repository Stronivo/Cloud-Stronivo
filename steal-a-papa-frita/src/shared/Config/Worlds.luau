--!strict
-- The five worlds. speedRequired is the Speed stat needed to open the portal.

export type WorldId = "City" | "Desert" | "Frozen" | "Volcano" | "Space"

export type WorldDef = {
	id: WorldId,
	name: string,
	order: number,
	speedRequired: number,
	color: Color3, -- portal / card colour
	ambient: Color3,
	fogColor: Color3,
	fogEnd: number,
	clockTime: number,
}

local LIST: { WorldDef } = {
	{
		id = "City",
		name = "Papas City",
		order = 1,
		speedRequired = 0,
		color = Color3.fromRGB(255, 194, 26),
		ambient = Color3.fromRGB(140, 130, 110),
		fogColor = Color3.fromRGB(200, 225, 255),
		fogEnd = 2000,
		clockTime = 14.5,
	},
	{
		id = "Desert",
		name = "Golden Desert",
		order = 2,
		speedRequired = 50_000,
		color = Color3.fromRGB(240, 180, 70),
		ambient = Color3.fromRGB(170, 140, 90),
		fogColor = Color3.fromRGB(255, 220, 160),
		fogEnd = 1500,
		clockTime = 16,
	},
	{
		id = "Frozen",
		name = "Frozen Fries",
		order = 3,
		speedRequired = 250_000,
		color = Color3.fromRGB(140, 210, 255),
		ambient = Color3.fromRGB(120, 150, 190),
		fogColor = Color3.fromRGB(220, 240, 255),
		fogEnd = 1200,
		clockTime = 12,
	},
	{
		id = "Volcano",
		name = "Volcano Papas",
		order = 4,
		speedRequired = 1_000_000,
		color = Color3.fromRGB(240, 70, 30),
		ambient = Color3.fromRGB(160, 70, 50),
		fogColor = Color3.fromRGB(120, 40, 30),
		fogEnd = 1000,
		clockTime = 19,
	},
	{
		id = "Space",
		name = "Space Fries",
		order = 5,
		speedRequired = 5_000_000,
		color = Color3.fromRGB(150, 90, 255),
		ambient = Color3.fromRGB(90, 80, 140),
		fogColor = Color3.fromRGB(20, 10, 40),
		fogEnd = 3000,
		clockTime = 0,
	},
}

local BY_ID: { [string]: WorldDef } = {}
for _, def in LIST do
	BY_ID[def.id] = def
	table.freeze(def)
end

local Worlds = {}

Worlds.LIST = table.freeze(LIST)
Worlds.START = "City" :: WorldId

function Worlds.get(id: string): WorldDef?
	return BY_ID[id]
end

return table.freeze(Worlds)
