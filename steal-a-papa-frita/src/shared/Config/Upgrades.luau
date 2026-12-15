--!strict
-- Base upgrades. Each upgrade has levels 0..maxLevel; cost(level) is the price
-- to go from `level` to `level + 1`.

export type UpgradeId = "Slots" | "LockDuration" | "CollectMultiplier" | "OfflineEarnings"

export type UpgradeDef = {
	id: UpgradeId,
	name: string,
	description: string,
	maxLevel: number,
	cost: (level: number) -> number,
}

local function geometric(base: number, growth: number): (number) -> number
	return function(level: number): number
		return math.floor(base * growth ^ level)
	end
end

local LIST: { UpgradeDef } = {
	{
		id = "Slots",
		name = "More Space",
		description = "+2 Papa slots in your base.",
		maxLevel = 5, -- 10 -> 20 slots
		cost = geometric(2_000, 6),
	},
	{
		id = "LockDuration",
		name = "Longer Lock",
		description = "+12 s of base lock.",
		maxLevel = 5, -- 60 -> 120 s
		cost = geometric(5_000, 5),
	},
	{
		id = "CollectMultiplier",
		name = "Double Harvest",
		description = "+10% cash when collecting.",
		maxLevel = 10,
		cost = geometric(3_000, 3.2),
	},
	{
		id = "OfflineEarnings",
		name = "Night Fryer",
		description = "Earn cash while offline (25%, up to 2 h).",
		maxLevel = 4, -- 30 min per level
		cost = geometric(20_000, 8),
	},
}

local BY_ID: { [string]: UpgradeDef } = {}
for _, def in LIST do
	BY_ID[def.id] = def
	table.freeze(def)
end

local Upgrades = {}

Upgrades.LIST = table.freeze(LIST)

Upgrades.BASE_SLOTS = 10
Upgrades.SLOTS_PER_LEVEL = 2
Upgrades.BASE_LOCK_SECONDS = 60
Upgrades.LOCK_SECONDS_PER_LEVEL = 12
Upgrades.COLLECT_BONUS_PER_LEVEL = 0.1
Upgrades.OFFLINE_RATE = 0.25
Upgrades.OFFLINE_SECONDS_PER_LEVEL = 30 * 60

function Upgrades.get(id: string): UpgradeDef?
	return BY_ID[id]
end

function Upgrades.slotCount(level: number): number
	return Upgrades.BASE_SLOTS + Upgrades.SLOTS_PER_LEVEL * level
end

function Upgrades.lockSeconds(level: number): number
	return Upgrades.BASE_LOCK_SECONDS + Upgrades.LOCK_SECONDS_PER_LEVEL * level
end

function Upgrades.collectMultiplier(level: number): number
	return 1 + Upgrades.COLLECT_BONUS_PER_LEVEL * level
end

function Upgrades.offlineSeconds(level: number): number
	return Upgrades.OFFLINE_SECONDS_PER_LEVEL * level
end

return table.freeze(Upgrades)
