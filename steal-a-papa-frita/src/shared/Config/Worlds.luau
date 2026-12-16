--!strict
-- The zones along the road (Layout.ZONE_ORDER), plus Home (the base area).
-- Wild Papa parents in a zone run at parentSpeed when they chase a thief, so the
-- further down the road, the faster you must be to bring a baby home.
-- speedRequired is the Speed stat at which you outrun the parent while carrying a
-- baby (Economy.walkSpeed * WILD_CARRY_SLOWDOWN > parentSpeed); shown in the menu.

export type WorldId =
	"Home"
	| "Farm"
	| "City"
	| "Desert"
	| "Candy"
	| "Frozen"
	| "Mushroom"
	| "Jungle"
	| "Volcano"

export type WorldDef = {
	id: WorldId,
	name: string,
	order: number,
	parentSpeed: number,
	speedRequired: number,
	color: Color3, -- arch / card colour
	ambient: Color3,
	fogColor: Color3,
	fogEnd: number,
	clockTime: number,
	tint: Color3, -- ColorCorrection tint while you are in the zone
}

local HOME: WorldDef = {
	id = "Home",
	name = "Papa Frita Town",
	order = 0,
	parentSpeed = 0,
	speedRequired = 0,
	color = Color3.fromRGB(255, 194, 26),
	ambient = Color3.fromRGB(140, 130, 110),
	fogColor = Color3.fromRGB(200, 225, 255),
	fogEnd = 2500,
	clockTime = 14.5,
	tint = Color3.fromRGB(255, 252, 245),
}

local LIST: { WorldDef } = {
	{
		id = "Farm",
		name = "Fry Valley",
		order = 1,
		parentSpeed = 13,
		speedRequired = 0,
		color = Color3.fromRGB(120, 200, 80),
		ambient = Color3.fromRGB(140, 135, 110),
		fogColor = Color3.fromRGB(205, 230, 255),
		fogEnd = 2500,
		clockTime = 14,
		tint = Color3.fromRGB(255, 250, 235),
	},
	{
		id = "City",
		name = "Fry City",
		order = 2,
		parentSpeed = 16,
		speedRequired = 120,
		color = Color3.fromRGB(255, 200, 60),
		ambient = Color3.fromRGB(150, 140, 150),
		fogColor = Color3.fromRGB(215, 225, 255),
		fogEnd = 2200,
		clockTime = 17,
		tint = Color3.fromRGB(250, 248, 255),
	},
	{
		id = "Desert",
		name = "Golden Desert",
		order = 3,
		parentSpeed = 20,
		speedRequired = 600,
		color = Color3.fromRGB(240, 180, 70),
		ambient = Color3.fromRGB(170, 140, 90),
		fogColor = Color3.fromRGB(255, 220, 160),
		fogEnd = 2000,
		clockTime = 16,
		tint = Color3.fromRGB(255, 236, 210),
	},
	{
		id = "Candy",
		name = "Candy Land",
		order = 4,
		parentSpeed = 25,
		speedRequired = 2_700,
		color = Color3.fromRGB(255, 130, 200),
		ambient = Color3.fromRGB(170, 120, 150),
		fogColor = Color3.fromRGB(255, 205, 235),
		fogEnd = 1800,
		clockTime = 15,
		tint = Color3.fromRGB(255, 240, 250),
	},
	{
		id = "Frozen",
		name = "Frozen Fries",
		order = 5,
		parentSpeed = 30,
		speedRequired = 12_000,
		color = Color3.fromRGB(140, 210, 255),
		ambient = Color3.fromRGB(120, 150, 190),
		fogColor = Color3.fromRGB(220, 240, 255),
		fogEnd = 1600,
		clockTime = 12,
		tint = Color3.fromRGB(230, 242, 255),
	},
	{
		id = "Mushroom",
		name = "Glow Mushrooms",
		order = 6,
		parentSpeed = 37,
		speedRequired = 85_000,
		color = Color3.fromRGB(170, 90, 255),
		ambient = Color3.fromRGB(140, 110, 175),
		fogColor = Color3.fromRGB(120, 90, 160),
		fogEnd = 1700,
		clockTime = 17.4,
		tint = Color3.fromRGB(240, 228, 255),
	},
	{
		id = "Jungle",
		name = "Wild Jungle",
		order = 7,
		parentSpeed = 44,
		speedRequired = 600_000,
		color = Color3.fromRGB(60, 190, 90),
		ambient = Color3.fromRGB(100, 140, 90),
		fogColor = Color3.fromRGB(170, 220, 160),
		fogEnd = 1400,
		clockTime = 13,
		tint = Color3.fromRGB(240, 255, 235),
	},
	{
		id = "Volcano",
		name = "Lava Empire",
		order = 8,
		parentSpeed = 51,
		speedRequired = 4_500_000,
		color = Color3.fromRGB(240, 70, 30),
		ambient = Color3.fromRGB(185, 110, 85),
		fogColor = Color3.fromRGB(170, 85, 60),
		fogEnd = 1600,
		clockTime = 16.3,
		tint = Color3.fromRGB(255, 228, 215),
	},
}

local BY_ID: { [string]: WorldDef } = { Home = HOME }
table.freeze(HOME)
for _, def in LIST do
	BY_ID[def.id] = def
	table.freeze(def)
end

local Worlds = {}

Worlds.LIST = table.freeze(LIST)
Worlds.HOME = BY_ID.Home
Worlds.START = "Home" :: WorldId

function Worlds.get(id: string): WorldDef?
	return BY_ID[id]
end

return table.freeze(Worlds)
