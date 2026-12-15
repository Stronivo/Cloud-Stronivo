--!strict
-- Treadmill tiers: the treadmill in your base runs at your highest owned tier.
-- speedPerTick is the Speed gained per second while training (server-checked).

export type TreadmillDef = {
	tier: number,
	name: string,
	speedPerTick: number,
	price: number, -- coins
	speedRequired: number,
	color: Color3,
}

local LIST: { TreadmillDef } = {
	{
		tier = 1,
		name = "Basic Treadmill",
		speedPerTick = 1,
		price = 0,
		speedRequired = 0,
		color = Color3.fromRGB(190, 190, 190),
	},
	{
		tier = 2,
		name = "Salty Treadmill",
		speedPerTick = 5,
		price = 500,
		speedRequired = 500,
		color = Color3.fromRGB(76, 217, 100),
	},
	{
		tier = 3,
		name = "Crispy Treadmill",
		speedPerTick = 25,
		price = 15_000,
		speedRequired = 10_000,
		color = Color3.fromRGB(47, 164, 255),
	},
	{
		tier = 4,
		name = "Turbo Treadmill",
		speedPerTick = 120,
		price = 400_000,
		speedRequired = 150_000,
		color = Color3.fromRGB(180, 76, 255),
	},
	{
		tier = 5,
		name = "Supersonic Treadmill",
		speedPerTick = 600,
		price = 8_000_000,
		speedRequired = 1_500_000,
		color = Color3.fromRGB(255, 176, 32),
	},
}

for _, def in LIST do
	table.freeze(def)
end

local Treadmills = {}

Treadmills.LIST = table.freeze(LIST)

function Treadmills.get(tier: number): TreadmillDef?
	return LIST[tier]
end

return table.freeze(Treadmills)
