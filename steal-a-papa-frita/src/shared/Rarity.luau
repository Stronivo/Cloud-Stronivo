--!strict
-- Rarity tiers: order, display names, colours and conveyor spawn weights.

export type RarityId = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret"

export type RarityInfo = {
	id: RarityId,
	order: number,
	label: string,
	color: Color3,
	weight: number, -- conveyor weight (0 = never rolled on a conveyor)
}

local LIST: { RarityInfo } = {
	{
		id = "Common",
		order = 1,
		label = "Común",
		color = Color3.fromRGB(190, 190, 190),
		weight = 60,
	},
	{
		id = "Uncommon",
		order = 2,
		label = "Poco Común",
		color = Color3.fromRGB(76, 217, 100),
		weight = 28,
	},
	{ id = "Rare", order = 3, label = "Rara", color = Color3.fromRGB(47, 164, 255), weight = 9 },
	{
		id = "Epic",
		order = 4,
		label = "Épica",
		color = Color3.fromRGB(180, 76, 255),
		weight = 2.5,
	},
	{
		id = "Legendary",
		order = 5,
		label = "Legendaria",
		color = Color3.fromRGB(255, 176, 32),
		weight = 0.45,
	},
	{
		id = "Mythic",
		order = 6,
		label = "Mítica",
		color = Color3.fromRGB(255, 79, 163),
		weight = 0.05,
	},
	{
		id = "Secret",
		order = 7,
		label = "Secreta",
		color = Color3.fromRGB(255, 59, 59),
		weight = 0,
	},
}

local BY_ID: { [string]: RarityInfo } = {}
for _, info in LIST do
	BY_ID[info.id] = info
end

local Rarity = {}

Rarity.LIST = LIST

function Rarity.get(id: string): RarityInfo
	return BY_ID[id] or LIST[1]
end

return Rarity
