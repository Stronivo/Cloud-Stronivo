--!strict
export type Skill =
	{ name: string, branch: string, max: number, per: number, desc: string, requires: string? }
return {
	-- exploration
	long_stride = {
		name = "Long Stride",
		branch = "Exploration",
		max = 3,
		per = 15,
		desc = "+15 maximum stamina per rank.",
	},
	light_foot = {
		name = "Light Foot",
		branch = "Exploration",
		max = 3,
		per = 0.12,
		desc = "Sprinting costs 12% less per rank.",
		requires = "long_stride",
	},
	rope_hand = {
		name = "Rope Hand",
		branch = "Exploration",
		max = 2,
		per = 6,
		desc = "Jump higher: +6 jump power per rank.",
		requires = "light_foot",
	},
	-- combat
	firm_grip = { name = "Firm Grip", branch = "Combat", max = 3, per = 0.1, desc = "+10% damage per rank." },
	hairline = {
		name = "Hairline Crack",
		branch = "Combat",
		max = 3,
		per = 0.05,
		desc = "+5% critical chance per rank.",
		requires = "firm_grip",
	},
	glaze_guard = {
		name = "Glaze Guard",
		branch = "Combat",
		max = 2,
		per = 0.08,
		desc = "Take 8% less damage per rank.",
		requires = "firm_grip",
	},
	-- creatures
	soft_voice = {
		name = "Soft Voice",
		branch = "Creatures",
		max = 1,
		per = 1,
		desc = "Wild mounts need one treat fewer.",
	},
	true_reins = {
		name = "True Reins",
		branch = "Creatures",
		max = 3,
		per = 0.07,
		desc = "+7% mount speed per rank.",
	},
	deep_lungs = {
		name = "Deep Lungs",
		branch = "Creatures",
		max = 3,
		per = 0.18,
		desc = "Mounts tire 18% slower per rank.",
		requires = "true_reins",
	},
	-- survival
	keen_eye = {
		name = "Keen Eye",
		branch = "Survival",
		max = 3,
		per = 0.25,
		desc = "+25% chance of double gathering per rank.",
	},
	twice_fired = {
		name = "Twice Fired",
		branch = "Survival",
		max = 3,
		per = 0.15,
		desc = "Heat hurts 15% less per rank.",
	},
	waste_not = {
		name = "Waste Not",
		branch = "Survival",
		max = 2,
		per = 0.15,
		desc = "15% chance per rank to keep crafting materials.",
		requires = "keen_eye",
	},
} :: { [string]: Skill }
