--!strict
-- What stands where. Offsets are relative to a site; every entry faces its centre
-- unless `turn` (degrees) says otherwise.
export type Entry = {
	prop: string,
	at: { number }?,
	ring: { number }?, -- count, radius, first angle in degrees
	scale: number?,
	turn: number?,
	sink: number?,
}
export type Scatter = {
	prop: string,
	region: string,
	zone: string?, -- a named circle in WorldDef instead of the whole region
	count: number,
	scale: { number },
	slope: number,
	height: { number },
	gap: number,
}

local Quests = require("./Quests")

local Settlements = {}

Settlements.Sites = {
	coolingbed = {
		{ prop = "firepit", at = { 16, -10 } },
		{ prop = "kilnarch", at = { 0, -36 }, scale = 0.7 },
		{ prop = "baskethouse", at = { -28, 14 } },
		{ prop = "lanternbush", ring = { 7, 40, 20 } },
	},
	hearthloom = {
		{ prop = "elderpaper", at = { 0, 0 } },
		{ prop = "baskethouse", ring = { 8, 66, 22 }, scale = 1.1 },
		{ prop = "stall", ring = { 3, 38, 190 } },
		{ prop = "workbench", at = { 14, 28 } },
		{ prop = "firepit", at = { -18, 30 } },
		{ prop = "lanternbush", ring = { 11, 48, 5 } },
		{ prop = "windkite", ring = { 3, 86, 60 } },
	},
	letterfall = {
		{ prop = "papertree2", ring = { 9, 32, 0 }, scale = 1.25 },
		{ prop = "lanternbush", ring = { 6, 17, 30 } },
	},
	clinkerrest = {
		{ prop = "firepit", at = { 0, 0 }, scale = 1.8 },
		{ prop = "kilnhouse", ring = { 7, 70, 12 } },
		{ prop = "watchkiln", ring = { 2, 90, 40 } },
		{ prop = "stall", ring = { 3, 34, 200 } },
		{ prop = "workbench", at = { 16, 30 } },
		{ prop = "kilnarch", at = { 0, 90 } },
	},
	glassgarden = {
		{ prop = "glassshard", ring = { 6, 12, 0 }, scale = 1.5 },
		{ prop = "glassshard", ring = { 11, 26, 15 } },
		{ prop = "glassshard", ring = { 14, 38, 5 }, scale = 0.7 },
	},
	highline = {
		{ prop = "baskethouse", ring = { 3, 36, 200 } },
		{ prop = "windkite", ring = { 6, 48, 0 } },
		{ prop = "firepit", at = { -8, 8 } },
		{ prop = "workbench", at = { 18, 4 } },
		{ prop = "stall", at = { 4, 26 } },
	},
	bellstack = { { prop = "bell", at = { 0, 0 } }, { prop = "windkite", ring = { 4, 36, 45 } } },
	hullhaven = {
		{ prop = "firepit", at = { 0, 0 } },
		{ prop = "hullhouse", ring = { 7, 62, 10 } },
		{ prop = "stall", ring = { 3, 32, 200 } },
		{ prop = "workbench", at = { 16, 26 } },
		{ prop = "windkite", ring = { 2, 84, 80 } },
	},
	sunkenkiln = {
		{ prop = "kilnhouse", at = { 0, 0 }, scale = 1.5 },
		{ prop = "saltfan", ring = { 10, 34, 0 }, scale = 1.4 },
	},
	kilnmouth = { { prop = "kilnarch", at = { 0, -20 } }, { prop = "slagrock", ring = { 5, 34, 200 } } },
	firingfloor = {
		{ prop = "kilnarch", at = { 0, -72 }, scale = 1.35 },
		{ prop = "firepit", ring = { 6, 62, 30 }, scale = 1.3 },
	},
} :: { [string]: { Entry } }

-- What a prop gives when gathered. `by` picks the item from the region.
Settlements.Yields =
	{
		reedclump = { item = "reed", amount = 2, reach = 9 },
		slagrock = { item = "clinker", amount = 2, reach = 13 },
		saltfan = { item = "salt_crust", amount = 2, reach = 12 },
		glassshard = { item = "glass_shard", amount = 1, reach = 11 },
		pickup = {
			by = {
				paperwood = "raw_clay",
				saltmirror = "raw_clay",
				slagmarch = "raw_clay",
				stacks = "gold_seam",
				greatkiln = "ember_heart",
			},
			amount = 1,
			reach = 9,
		},
	} :: { [string]: { item: string?, by: { [string]: string }?, amount: number, reach: number } }

-- One-time finds. `quest` ones exist only while that quest asks for them.
export type Find = { item: string, prop: string, site: string, at: { number }, quest: string? }
Settlements.Finds = {
	letter = {
		item = "undelivered_letter",
		prop = "letter",
		site = "letterfall",
		at = { 3, -4 },
		quest = "c1_letter",
	},
	tongue = {
		item = "bell_tongue",
		prop = "belltongue",
		site = "sunkenkiln",
		at = { 0, 17 },
		quest = "c3_bell",
	},
	mark_bed = { item = "maker_mark", prop = "makermark", site = "coolingbed", at = { -30, -22 } },
	mark_stacks = { item = "maker_mark", prop = "makermark", site = "highline", at = { 38, -28 } },
	mark_glass = { item = "maker_mark", prop = "makermark", site = "glassgarden", at = { 0, 2 } },
	mark_salt = { item = "maker_mark", prop = "makermark", site = "hullhaven", at = { -52, 48 } },
	mark_kiln = { item = "maker_mark", prop = "makermark", site = "kilnmouth", at = { 22, 14 } },
} :: { [string]: Find }

-- `profile` needs only `done`, `quests` and `inventory`.
function Settlements.canFind(profile: any, id: string): boolean
	local find = Settlements.Finds[id]
	if find.quest then
		-- a lost quest item can be picked up again while the quest runs
		local asked = false
		local state = profile.quests[find.quest]
		if state then
			local step = Quests[find.quest].steps[state.step]
			asked = step ~= nil and step.kind == "collect" and step.target == find.item
		end
		return asked and (profile.inventory[find.item] or 0) == 0
	end
	return not profile.done["find_" .. id]
end

Settlements.Scatter = {
	{
		prop = "meadow",
		region = "paperwood",
		count = 900,
		scale = { 0.8, 1.7 },
		slope = 0.9,
		height = { 3, 130 },
		gap = 6,
	},
	{
		prop = "meadow",
		region = "stacks",
		count = 520,
		scale = { 0.8, 1.7 },
		slope = 0.9,
		height = { 8, 250 },
		gap = 6,
	},
	{
		prop = "greatmoss",
		region = "paperwood",
		count = 26,
		scale = { 0.8, 1.25 },
		slope = 0.7,
		height = { 8, 130 },
		gap = 62,
	},
	{
		prop = "broadleaf",
		region = "paperwood",
		count = 150,
		scale = { 0.6, 1.4 },
		slope = 1.1,
		height = { 3, 130 },
		gap = 13,
	},
	{
		prop = "fern",
		region = "paperwood",
		count = 420,
		scale = { 0.8, 1.9 },
		slope = 1.3,
		height = { 2, 130 },
		gap = 6,
	},
	{
		prop = "spirebloom",
		region = "paperwood",
		count = 130,
		scale = { 0.7, 1.4 },
		slope = 1,
		height = { 3, 130 },
		gap = 10,
	},
	{
		prop = "fern",
		region = "stacks",
		count = 150,
		scale = { 0.8, 1.6 },
		slope = 1.2,
		height = { 8, 250 },
		gap = 8,
	},
	{
		prop = "broadleaf",
		region = "stacks",
		count = 50,
		scale = { 0.6, 1.1 },
		slope = 1,
		height = { 8, 250 },
		gap = 14,
	},
	{
		prop = "lampcap",
		region = "paperwood",
		zone = "Grove",
		count = 30,
		scale = { 0.7, 1.3 },
		slope = 0.9,
		height = { 4, 130 },
		gap = 26,
	},
	{
		prop = "lampbud",
		region = "paperwood",
		zone = "Grove",
		count = 80,
		scale = { 0.8, 1.6 },
		slope = 1,
		height = { 3, 130 },
		gap = 9,
	},
	{
		prop = "mossoak",
		region = "paperwood",
		count = 260,
		scale = { 0.75, 1.5 },
		slope = 0.9,
		height = { 5, 130 },
		gap = 17,
	},
	{
		prop = "mossoak",
		region = "stacks",
		count = 120,
		scale = { 0.6, 1.1 },
		slope = 0.8,
		height = { 8, 250 },
		gap = 18,
	},
	{
		prop = "reedclump",
		region = "paperwood",
		count = 190,
		scale = { 0.8, 1.5 },
		slope = 0.8,
		height = { 1, 130 },
		gap = 7,
	},
	{
		prop = "reedclump",
		region = "saltmirror",
		count = 50,
		scale = { 0.7, 1.2 },
		slope = 0.8,
		height = { 0.5, 12 },
		gap = 9,
	},
	{
		prop = "papertree",
		region = "paperwood",
		count = 105,
		scale = { 0.8, 1.5 },
		slope = 0.7,
		height = { 6, 130 },
		gap = 17,
	},
	{
		prop = "papertree2",
		region = "paperwood",
		count = 60,
		scale = { 0.7, 1.3 },
		slope = 0.7,
		height = { 6, 130 },
		gap = 15,
	},
	{
		prop = "elderpaper",
		region = "paperwood",
		count = 4,
		scale = { 0.6, 0.8 },
		slope = 0.5,
		height = { 14, 90 },
		gap = 60,
	},
	{
		prop = "lanternbush",
		region = "paperwood",
		count = 90,
		scale = { 0.8, 1.5 },
		slope = 0.8,
		height = { 4, 130 },
		gap = 8,
	},
	{
		prop = "papertree2",
		region = "stacks",
		count = 46,
		scale = { 0.6, 1 },
		slope = 0.7,
		height = { 12, 250 },
		gap = 14,
	},
	{
		prop = "windkite",
		region = "stacks",
		count = 16,
		scale = { 0.8, 1.2 },
		slope = 0.5,
		height = { 60, 250 },
		gap = 40,
	},
	{
		prop = "lanternbush",
		region = "stacks",
		count = 34,
		scale = { 0.7, 1.1 },
		slope = 0.8,
		height = { 12, 250 },
		gap = 10,
	},
	{
		prop = "slagrock",
		region = "slagmarch",
		count = 100,
		scale = { 0.6, 1.7 },
		slope = 1.4,
		height = { 6, 160 },
		gap = 16,
	},
	{
		prop = "glassshard",
		region = "slagmarch",
		count = 24,
		scale = { 0.6, 1.1 },
		slope = 0.9,
		height = { 6, 160 },
		gap = 26,
	},
	{
		prop = "slagrock",
		region = "greatkiln",
		count = 44,
		scale = { 0.9, 2.2 },
		slope = 1.6,
		height = { 40, 330 },
		gap = 26,
	},
	{
		prop = "saltfan",
		region = "saltmirror",
		count = 100,
		scale = { 0.8, 2.2 },
		slope = 1.2,
		height = { -60, 9 },
		gap = 14,
	},
	{
		prop = "glassshard",
		region = "saltmirror",
		count = 26,
		scale = { 0.5, 1 },
		slope = 0.8,
		height = { 1, 14 },
		gap = 24,
	},
	{
		prop = "pickup",
		region = "paperwood",
		count = 55,
		scale = { 0.9, 1.3 },
		slope = 0.8,
		height = { 4, 130 },
		gap = 24,
	},
	{
		prop = "pickup",
		region = "saltmirror",
		count = 18,
		scale = { 0.9, 1.3 },
		slope = 0.8,
		height = { 0.5, 14 },
		gap = 30,
	},
	{
		prop = "pickup",
		region = "slagmarch",
		count = 16,
		scale = { 0.9, 1.3 },
		slope = 0.8,
		height = { 6, 160 },
		gap = 40,
	},
	{
		prop = "pickup",
		region = "stacks",
		count = 7,
		scale = { 0.9, 1.3 },
		slope = 0.8,
		height = { 30, 250 },
		gap = 70,
	},
	{
		prop = "pickup",
		region = "greatkiln",
		count = 9,
		scale = { 0.9, 1.3 },
		slope = 0.8,
		height = { 60, 330 },
		gap = 40,
	},
} :: { Scatter }

return Settlements
