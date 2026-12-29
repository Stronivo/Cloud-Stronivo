--!strict
export type Recipe = { id: string, out: string, count: number, needs: { [string]: number }, level: number }
return {
	{ id = "arrow", out = "arrow", count = 10, needs = { reed = 3, clinker = 1 }, level = 1 },
	{ id = "clay_patch", out = "clay_patch", count = 2, needs = { raw_clay = 3, reed = 1 }, level = 1 },
	{ id = "salt_tea", out = "salt_tea", count = 2, needs = { salt_crust = 2, reed = 2 }, level = 2 },
	{ id = "honey_wick", out = "honey_wick", count = 1, needs = { reed = 4, raw_clay = 2 }, level = 2 },
	{
		id = "mineral_lick",
		out = "mineral_lick",
		count = 1,
		needs = { salt_crust = 2, clinker = 3 },
		level = 3,
	},
	{
		id = "brine_shrimp",
		out = "brine_shrimp",
		count = 1,
		needs = { salt_crust = 4, raw_clay = 1 },
		level = 3,
	},
	{ id = "fork_spear", out = "fork_spear", count = 1, needs = { reed = 8, clinker = 6 }, level = 2 },
	{
		id = "tile_coat",
		out = "tile_coat",
		count = 1,
		needs = { clinker = 14, raw_clay = 12, ember_heart = 1 },
		level = 5,
	},
	{
		id = "glass_sickle",
		out = "glass_sickle",
		count = 1,
		needs = { glass_shard = 10, gold_seam = 1 },
		level = 7,
	},
	{
		id = "string_bow",
		out = "string_bow",
		count = 1,
		needs = { kite_silk = 6, gold_seam = 2, reed = 12 },
		level = 9,
	},
	{ id = "gold_mend", out = "gold_mend", count = 1, needs = { gold_seam = 1, clay_patch = 1 }, level = 5 },
} :: { Recipe }
