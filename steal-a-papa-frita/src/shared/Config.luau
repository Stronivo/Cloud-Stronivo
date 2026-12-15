--!strict
-- Tunable gameplay values. Replicated to clients: nothing secret here, and the
-- server never trusts a client-reported value that comes from this file.

export type TrailItem = {
	id: string,
	name: string,
	price: number,
	color0: Color3,
	color1: Color3,
}

local TRAILS: { TrailItem } = {
	{
		id = "Sky",
		name = "Sky Trail",
		price = 40,
		color0 = Color3.fromRGB(120, 200, 255),
		color1 = Color3.fromRGB(255, 255, 255),
	},
	{
		id = "Lava",
		name = "Lava Trail",
		price = 90,
		color0 = Color3.fromRGB(255, 80, 20),
		color1 = Color3.fromRGB(255, 220, 60),
	},
	{
		id = "Toxic",
		name = "Toxic Trail",
		price = 150,
		color0 = Color3.fromRGB(90, 255, 90),
		color1 = Color3.fromRGB(20, 120, 40),
	},
	{
		id = "Galaxy",
		name = "Galaxy Trail",
		price = 300,
		color0 = Color3.fromRGB(170, 80, 255),
		color1 = Color3.fromRGB(40, 20, 120),
	},
	{
		id = "Rainbow",
		name = "Rainbow Trail",
		price = 600,
		color0 = Color3.fromRGB(255, 60, 160),
		color1 = Color3.fromRGB(60, 220, 255),
	},
}

local Config = {
	GAME_NAME = "Sky Tower Obby",

	-- Course
	STAGE_COUNT = 40,
	STAGE_RISE = 6, -- studs climbed per stage
	FALL_RESET_DEPTH = 45, -- falling this far below your checkpoint teleports you back

	-- Economy
	STAGE_FIRST_CLEAR_REWARD = 5, -- + stage number, only the first time a stage is ever reached
	FINISH_REWARD = 250,
	COIN_VALUE = 1,
	COIN_RESPAWN_SECONDS = 30,

	-- Speed upgrade (bought with coins)
	BASE_WALKSPEED = 16,
	SPEED_PER_LEVEL = 2,
	SPEED_LEVEL_COSTS = { 50, 120, 250, 450, 800 } :: { number },

	TRAILS = TRAILS,

	-- Developer Product id for "Skip Stage" (Robux). 0 = button hidden.
	-- Create the product on the Creator Dashboard and paste its id here.
	SKIP_STAGE_PRODUCT_ID = 0,

	-- Saving
	DATASTORE_NAME = "SkyTowerObby_PlayerData_v1",
	AUTOSAVE_INTERVAL = 60,
	SESSION_LOCK_SECONDS = 1800,
}

function Config.getTrail(id: string): TrailItem?
	for _, trail in TRAILS do
		if trail.id == id then
			return trail
		end
	end
	return nil
end

return table.freeze(Config)
