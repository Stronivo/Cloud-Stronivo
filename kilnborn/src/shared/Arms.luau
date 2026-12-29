--!strict
-- Held weapons as shape pieces on the hand or back. Same format as Figure.
local Figure = require("./Figure")

local WOOD, IRON, GLASS, EMBER, GOLD, CLOTH =
	{ 118, 80, 56 }, { 70, 64, 68 }, { 178, 226, 216 }, { 255, 138, 52 }, { 240, 190, 82 }, { 170, 74, 44 }

local function piece(
	limb: string,
	name: string,
	shape: string,
	pos: { number },
	size: { number },
	color: { number },
	material: string,
	rot: { number }?
): Figure.Piece
	return {
		limb = limb,
		name = name,
		shape = shape,
		pos = pos,
		size = size,
		color = color,
		material = material,
		rot = rot,
	}
end

-- Weapons point forward (-Z) from the right hand.
local function hand(
	name: string,
	shape: string,
	z: number,
	size: { number },
	color: { number },
	material: string,
	y: number?,
	rot: { number }?
)
	return piece("RightHand", name, shape, { -0.14, y or 0, z }, size, color, material, rot)
end

local Arms: { [string]: { Figure.Piece } } = {
	rib_knife = {
		hand("Grip", "Block", 0, { 0.2, 0.24, 0.8 }, WOOD, "Wood"),
		hand("Rib", "Ball", -1.1, { 0.12, 0.62, 1.7 }, { 226, 206, 170 }, "Wood"),
	},
	fork_spear = {
		hand("Shaft", "Block", -1.2, { 0.18, 0.18, 6.2 }, WOOD, "Wood"),
		hand("Cross", "Block", -4.3, { 0.9, 0.18, 0.18 }, IRON, "Metal"),
		piece("RightHand", "TineL", "Block", { -0.54, 0, -5 }, { 0.14, 0.14, 1.5 }, IRON, "Metal"),
		piece("RightHand", "TineR", "Block", { 0.26, 0, -5 }, { 0.14, 0.14, 1.5 }, IRON, "Metal"),
	},
	slag_maul = {
		hand("Haft", "Block", -1.2, { 0.24, 0.24, 4 }, WOOD, "Wood"),
		hand("Head", "Ball", -3.4, { 1.5, 2.2, 1.5 }, IRON, "Basalt"),
		hand("Vein", "Ball", -3.42, { 1.56, 0.4, 1.56 }, EMBER, "Neon"),
	},
	glass_sickle = {
		hand("Grip", "Block", 0, { 0.2, 0.2, 1 }, CLOTH, "Fabric"),
		hand("BladeA", "Block", -1.2, { 0.1, 0.4, 1.7 }, GLASS, "Glass", 0.2, { 18, 0, 0 }),
		hand("BladeB", "Block", -2.4, { 0.1, 0.34, 1.3 }, GLASS, "Glass", 0.1, { -38, 0, 0 }),
	},
	wardens_poker = {
		hand("Rod", "Block", -1.8, { 0.22, 0.22, 6 }, IRON, "Metal"),
		hand("Hook", "Block", -4.5, { 0.22, 1, 0.26 }, IRON, "Metal", 0.4),
		hand("Heat", "Block", -4.9, { 0.26, 0.26, 0.9 }, EMBER, "Neon"),
	},
}

local function bow(limbColor: { number }, accent: { number }, accentMaterial: string): { Figure.Piece }
	return {
		piece(
			"UpperTorso",
			"BowGrip",
			"Block",
			{ 0.1, 0.1, 0.92 },
			{ 0.2, 0.9, 0.2 },
			CLOTH,
			"Fabric",
			{ 0, 0, 35 }
		),
		piece(
			"UpperTorso",
			"BowTop",
			"Block",
			{ -0.62, 1.02, 0.9 },
			{ 0.15, 1.7, 0.15 },
			limbColor,
			"Wood",
			{ 0, 0, 52 }
		),
		piece(
			"UpperTorso",
			"BowLow",
			"Block",
			{ 0.5, -0.92, 0.9 },
			{ 0.15, 1.7, 0.15 },
			limbColor,
			"Wood",
			{ 0, 0, 16 }
		),
		piece(
			"UpperTorso",
			"BowTip",
			"Ball",
			{ -1.28, 1.54, 0.9 },
			{ 0.26, 0.26, 0.26 },
			accent,
			accentMaterial
		),
	}
end
Arms.reed_bow = bow({ 206, 172, 104 }, GOLD, "Foil")
Arms.rib_bow = bow({ 232, 220, 200 }, { 52, 134, 136 }, "SmoothPlastic")
Arms.string_bow = bow({ 104, 58, 82 }, GOLD, "Neon")

return Arms
