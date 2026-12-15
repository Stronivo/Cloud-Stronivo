--!strict
-- Treadmill tiers. Owning tier N lets you use treadmills 1..N.
-- speedPerTick is granted once per second while running on it (server-checked).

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
		name = "Cinta Básica",
		speedPerTick = 1,
		price = 0,
		speedRequired = 0,
		color = Color3.fromRGB(190, 190, 190),
	},
	{
		tier = 2,
		name = "Cinta Salada",
		speedPerTick = 5,
		price = 500,
		speedRequired = 500,
		color = Color3.fromRGB(76, 217, 100),
	},
	{
		tier = 3,
		name = "Cinta Crujiente",
		speedPerTick = 25,
		price = 15_000,
		speedRequired = 10_000,
		color = Color3.fromRGB(47, 164, 255),
	},
	{
		tier = 4,
		name = "Cinta Turbo",
		speedPerTick = 120,
		price = 400_000,
		speedRequired = 150_000,
		color = Color3.fromRGB(180, 76, 255),
	},
	{
		tier = 5,
		name = "Cinta Supersónica",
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
