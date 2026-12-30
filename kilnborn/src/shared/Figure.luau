--!strict
-- The ceramic body. Every piece is welded to a limb of a hidden R15 rig, so the
-- same list dresses players, townspeople and the character creator preview.
-- The body itself is the model "figure" (blender/figure.py); `pieces` gives
-- plain shapes that stand in for it when it could not be loaded.
export type Rgb = { number }
export type Style = { glaze: Rgb, seam: Rgb, shawl: Rgb, mask: string, crest: string }
export type Piece = {
	limb: string,
	name: string,
	shape: string,
	pos: { number },
	size: { number },
	color: Rgb,
	material: string,
	rot: { number }?,
	shine: number?,
}

local Looks = require("./Looks")
local INK: Rgb = { 38, 33, 38 }
local BONE: Rgb = { 240, 232, 216 }

local Figure = {}

-- The rig the body was modelled for: tall and slim.
Figure.Rig =
	{ WidthScale = 0.8, DepthScale = 0.8, HeightScale = 1.04, BodyTypeScale = 1, ProportionScale = 0 }

-- Where each piece of the tail hangs, from the middle of the root part: TAIL in
-- blender/figure.py. The client bends it (Controllers/Tails).
Figure.Hips = { 0, -0.768, 0 }
Figure.Tail = {
	{ 0, -0.86, 0.22 },
	{ 0, -1.0, 0.56 },
	{ 0, -1.28, 0.86 },
	{ 0, -1.66, 1.06 },
	{ 0, -2.08, 1.2 },
	{ 0, -2.5, 1.34 },
	{ 0, -2.88, 1.56 },
	{ 0, -3.14, 1.9 },
	{ 0, -3.18, 2.3 },
}

function Figure.description(): HumanoidDescription
	local description = Instance.new("HumanoidDescription")
	for key, value in Figure.Rig do
		(description :: any)[key] = value
	end
	return description
end

-- Which limb a mesh called <limb>.<kind>[.<option>] belongs to and its colour;
-- nil if this look does not wear it.
function Figure.mesh(name: string, s: Style): (string?, Rgb?)
	local parts = string.split(name, ".")
	local limb, kind, option = parts[1], parts[2], parts[3]
	if option and option ~= s.mask and option ~= s.crest then
		return nil, nil
	end
	if kind == "glaze" then
		return limb, s.glaze
	elseif kind == "seam" then
		return limb, s.seam
	elseif kind == "ember" then
		return limb, { 255, 132, 52 }
	elseif kind == "cloth" then
		return limb, s.shawl
	end
	return limb, { 255, 255, 255 } -- painted in the model
end

function Figure.style(look: any): Style
	return {
		glaze = (Looks.glaze :: any)[look.glaze],
		seam = (Looks.seam :: any)[look.seam],
		shawl = (Looks.shawl :: any)[look.shawl],
		mask = look.mask,
		crest = look.crest,
	}
end

function Figure.pieces(s: Style): { Piece }
	local out: { Piece } = {}
	local function add(
		limb: string,
		name: string,
		shape: string,
		pos: { number },
		size: { number },
		kind: string,
		rot: { number }?
	)
		local color, material, shine = s.glaze, "SmoothPlastic", 0.07
		if kind == "seam" then
			color, material, shine = s.seam, "Foil", 0.15
		elseif kind == "cloth" then
			color, material, shine = s.shawl, "Fabric", 0
		elseif kind == "ink" then
			color, material, shine = INK, "SmoothPlastic", 0.25
		elseif kind == "bone" then
			color, material, shine = BONE, "SmoothPlastic", 0.1
		end
		table.insert(out, {
			limb = limb,
			name = name,
			shape = shape,
			pos = pos,
			size = size,
			color = color,
			material = material,
			rot = rot,
			shine = shine,
		})
	end

	-- torso: a shouldered jar with a mended crack down the front
	add("UpperTorso", "Jar", "Ball", { 0, 0, 0 }, { 1.7, 2.1, 1.25 }, "glaze")
	add("UpperTorso", "Collar", "Cylinder", { 0, 0.98, 0 }, { 0.72, 0.3, 0.72 }, "seam")
	add("UpperTorso", "CrackA", "Block", { 0.2, 0.2, -0.6 }, { 0.07, 0.56, 0.1 }, "seam", { 0, 0, 28 })
	add("UpperTorso", "CrackB", "Block", { 0.17, -0.18, -0.6 }, { 0.07, 0.42, 0.1 }, "seam", { 0, 0, -34 })
	add("UpperTorso", "CrackC", "Block", { 0.13, -0.52, -0.54 }, { 0.07, 0.44, 0.1 }, "seam", { 0, 0, 22 })
	add("UpperTorso", "Shawl", "Ball", { 0, 0.58, 0.04 }, { 2.05, 0.85, 1.6 }, "cloth")
	add("UpperTorso", "ShawlTail", "Block", { -0.42, -0.1, 0.72 }, { 0.72, 1.7, 0.1 }, "cloth", { 7, 0, 5 })
	add("UpperTorso", "Clasp", "Ball", { -0.44, 0.52, -0.72 }, { 0.3, 0.3, 0.2 }, "seam")
	add("LowerTorso", "Hips", "Ball", { 0, 0.05, 0 }, { 1.3, 1, 1.05 }, "glaze")
	add("LowerTorso", "Belt", "Cylinder", { 0, 0.2, 0 }, { 1.3, 0.26, 1.3 }, "cloth")
	add("LowerTorso", "ApronFront", "Block", { 0, -0.55, -0.56 }, { 0.72, 1.4, 0.08 }, "cloth", { 5, 0, 0 })
	add("LowerTorso", "ApronBack", "Block", { 0, -0.5, 0.56 }, { 0.86, 1.3, 0.08 }, "cloth", { -5, 0, 0 })

	for _, side in { "Left", "Right" } do
		local inward = if side == "Left" then 0.14 else -0.14
		add(side .. "UpperArm", "Shoulder", "Ball", { inward, 0.36, 0 }, { 0.72, 0.72, 0.72 }, "glaze")
		add(side .. "UpperArm", "Arm", "Ball", { inward, -0.05, 0 }, { 0.54, 1.35, 0.54 }, "glaze")
		add(side .. "LowerArm", "Elbow", "Cylinder", { inward, 0.42, 0 }, { 0.5, 0.12, 0.5 }, "seam")
		add(side .. "LowerArm", "Forearm", "Ball", { inward, -0.05, 0 }, { 0.56, 1.2, 0.56 }, "glaze")
		add(side .. "Hand", "Palm", "Ball", { inward, 0, 0 }, { 0.46, 0.56, 0.46 }, "glaze")
		add(side .. "UpperLeg", "Thigh", "Ball", { 0, 0, 0 }, { 0.76, 1.55, 0.78 }, "glaze")
		add(side .. "LowerLeg", "Knee", "Cylinder", { 0, 0.46, 0 }, { 0.6, 0.12, 0.6 }, "seam")
		add(side .. "LowerLeg", "Shin", "Ball", { 0, -0.05, 0 }, { 0.62, 1.45, 0.64 }, "glaze")
		add(side .. "Foot", "Foot", "Ball", { 0, 0, -0.12 }, { 0.6, 0.42, 1.05 }, "glaze")
	end

	-- head and mask
	add("Head", "Skull", "Ball", { 0, 0.05, 0.05 }, { 1.2, 1.36, 1.2 }, "glaze")
	if s.mask == "tall" then
		add("Head", "Mask", "Ball", { 0, 0.12, -0.42 }, { 0.84, 1.56, 0.42 }, "bone")
	elseif s.mask == "split" then
		add("Head", "Mask", "Ball", { 0, 0.03, -0.42 }, { 1.02, 1.2, 0.42 }, "bone")
		add("Head", "SplitA", "Block", { 0.05, 0.3, -0.6 }, { 0.06, 0.52, 0.08 }, "seam", { 0, 0, 16 })
		add("Head", "SplitB", "Block", { -0.02, -0.2, -0.61 }, { 0.06, 0.54, 0.08 }, "seam", { 0, 0, -12 })
	else
		add("Head", "Mask", "Ball", { 0, 0.03, -0.42 }, { 1.02, 1.2, 0.42 }, "bone")
	end
	if s.mask == "brow" then
		add("Head", "BrowL", "Block", { -0.23, 0.28, -0.6 }, { 0.36, 0.09, 0.12 }, "ink", { 0, 0, -14 })
		add("Head", "BrowR", "Block", { 0.23, 0.28, -0.6 }, { 0.36, 0.09, 0.12 }, "ink", { 0, 0, 14 })
	end
	add("Head", "EyeL", "Ball", { -0.22, 0.08, -0.58 }, { 0.15, 0.24, 0.12 }, "ink")
	add("Head", "EyeR", "Ball", { 0.22, 0.08, -0.58 }, { 0.15, 0.24, 0.12 }, "ink")

	if s.crest == "spout" then
		add("Head", "Neck", "Cylinder", { 0, 0.76, 0.12 }, { 0.44, 0.44, 0.44 }, "glaze", { -14, 0, 0 })
		add("Head", "Lip", "Cylinder", { 0, 0.98, 0.18 }, { 0.62, 0.12, 0.62 }, "seam", { -14, 0, 0 })
	elseif s.crest == "handles" then
		add("Head", "HandleL", "Ball", { -0.68, 0.24, 0.05 }, { 0.22, 0.72, 0.42 }, "glaze", { 0, 0, 14 })
		add("Head", "HandleR", "Ball", { 0.68, 0.24, 0.05 }, { 0.22, 0.72, 0.42 }, "glaze", { 0, 0, -14 })
		add("Head", "Rim", "Cylinder", { 0, 0.66, 0.05 }, { 0.6, 0.12, 0.6 }, "seam")
	elseif s.crest == "reeds" then
		add("Head", "Tie", "Cylinder", { 0, 0.66, 0.2 }, { 0.36, 0.18, 0.36 }, "cloth", { -20, 0, 0 })
		for i = 1, 5 do
			local lean = (i - 3) * 13
			add(
				"Head",
				"Reed" .. i,
				"Cylinder",
				{ -lean * 0.012, 1.1, 0.34 },
				{ 0.09, 0.95 + (i % 2) * 0.24, 0.09 },
				if i % 2 == 0 then "seam" else "cloth",
				{ -18, 0, lean }
			)
		end
	elseif s.crest == "fin" then
		add("Head", "Fin", "Ball", { 0, 0.62, 0.22 }, { 0.12, 0.95, 1.15 }, "cloth", { -20, 0, 0 })
		add("Head", "FinSpine", "Ball", { 0, 0.55, 0.16 }, { 0.17, 0.66, 0.9 }, "seam", { -20, 0, 0 })
	end
	return out
end

return Figure
