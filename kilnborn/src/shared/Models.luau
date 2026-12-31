--!strict
-- Shared shape specs for creatures and props. Models that have meshes (see
-- blender/creatures.py and blender/plants.py) are drawn with those instead, but
-- creatures still take their hinges and movement from here, matched by name.
-- Forward is -Z. Units are studs. Origin is the creature's centre / prop's base.
export type Part = {
	name: string,
	shape: string, -- Block | Ball | Cylinder | Wedge
	pos: { number },
	size: { number },
	color: { number },
	material: string,
	rot: { number }?,
	hinge: { number }?,
	anim: string?, -- wing | leg | tail | head | fin | claw | bob
	side: number?,
	phase: number?,
	style: string?, -- hint for the Blender builder
	light: number?,
}
export type Model = { parts: { Part }, ground: number }

local C = {
	cream = { 240, 226, 196 },
	ink = { 47, 40, 45 },
	rust = { 170, 74, 44 },
	ochre = { 214, 150, 62 },
	celadon = { 143, 186, 164 },
	clay = { 178, 112, 82 },
	brick = { 140, 70, 52 },
	soot = { 52, 48, 50 },
	ember = { 255, 138, 52 },
	gold = { 240, 190, 82 },
	bark = { 204, 180, 152 },
	leafA = { 206, 74, 48 },
	leafB = { 236, 168, 66 },
	wood = { 118, 80, 56 },
	rose = { 232, 158, 160 },
	teal = { 52, 134, 136 },
	glass = { 178, 226, 216 },
	straw = { 206, 172, 104 },
	stone = { 196, 160, 120 },
	bone = { 232, 220, 200 },
	plum = { 104, 58, 82 },
	raw = { 158, 146, 138 },
	mossA = { 74, 118, 58 },
	mossB = { 96, 140, 66 },
	mossC = { 122, 160, 78 },
	jade = { 42, 104, 82 },
	bloom = { 214, 78, 128 },
	violet = { 146, 92, 178 },
	lamp = { 90, 226, 214 },
	slate = { 112, 104, 104 },
}

local function p(
	name: string,
	shape: string,
	pos: { number },
	size: { number },
	color: { number },
	material: string,
	extra: any?
): Part
	local part: any =
		{ name = name, shape = shape, pos = pos, size = size, color = color, material = material }
	if extra then
		for k, v in extra do
			part[k] = v
		end
	end
	return part
end

-- Adds a left and right copy of a part.
local function pair(
	list: { Part },
	name: string,
	shape: string,
	pos: { number },
	size: { number },
	color: { number },
	material: string,
	extra: any?
)
	for _, side in { -1, 1 } do
		local e: any = table.clone(extra or {})
		e.side = side
		if e.hinge then
			e.hinge = { e.hinge[1] * side, e.hinge[2], e.hinge[3] }
		end
		if e.rot then
			e.rot = { e.rot[1], e.rot[2] * side, e.rot[3] * side }
		end
		if e.phase and side == 1 then
			e.phase += 0.5
		end
		table.insert(
			list,
			p(
				name .. (if side < 0 then "L" else "R"),
				shape,
				{ pos[1] * side, pos[2], pos[3] },
				size,
				color,
				material,
				e
			)
		)
	end
end

local Models = { Creatures = {} :: { [string]: Model }, Props = {} :: { [string]: Model }, Colors = C }

local function moth(body: { number }, wing: { number }, mark: { number }): { Part }
	local l = {
		p("Thorax", "Ball", { 0, 0, -0.5 }, { 4.2, 4, 5 }, body, "Fabric", { style = "fluff" }),
		p(
			"Abdomen",
			"Ball",
			{ 0, -0.5, 4 },
			{ 3.4, 3.2, 7 },
			wing,
			"Fabric",
			{ style = "segments", anim = "tail", hinge = { 0, 0, 1.5 } }
		),
		p(
			"Head",
			"Ball",
			{ 0, 0.5, -3.7 },
			{ 2.6, 2.4, 2.4 },
			body,
			"Fabric",
			{ style = "fluff", anim = "head", hinge = { 0, 0, -2.6 } }
		),
		p("Saddle", "Block", { 0, 2, 0 }, { 2.6, 0.5, 3 }, C.rust, "Fabric", { style = "saddle" }),
	}
	pair(l, "Eye", "Ball", { 0.95, 0.7, -4.4 }, { 0.8, 0.8, 0.8 }, C.ink, "Glass", {})
	pair(
		l,
		"Antenna",
		"Block",
		{ 1.5, 2.3, -5 },
		{ 1.2, 2.6, 0.25 },
		mark,
		"Fabric",
		{ style = "feather", rot = { -25, 0, -25 }, anim = "head", hinge = { 0.5, 1.4, -4.4 } }
	)
	pair(
		l,
		"ForeWing",
		"Block",
		{ 8.4, 0.9, -1.2 },
		{ 13.5, 0.3, 8 },
		wing,
		"Fabric",
		{ style = "forewing", anim = "wing", hinge = { 1.7, 0.9, -1 } }
	)
	pair(
		l,
		"HindWing",
		"Block",
		{ 6, 0.6, 4.6 },
		{ 8.6, 0.28, 6.6 },
		mark,
		"Fabric",
		{ style = "hindwing", anim = "wing", hinge = { 1.6, 0.6, 2.6 }, phase = 0.06 }
	)
	pair(l, "Leg", "Block", { 1.2, -2.3, -1.2 }, { 0.4, 2, 0.4 }, C.ink, "SmoothPlastic", { style = "leg" })
	-- wings beat together, so undo the left/right phase offset
	for _, part in l do
		if part.anim == "wing" then
			part.phase = if string.find(part.name, "Hind") then 0.06 else 0
		end
	end
	return l
end

Models.Creatures.vellwing = { ground = 3.2, parts = moth(C.cream, C.straw, C.rust) }
Models.Creatures.goldwing = { ground = 3.2, parts = moth(C.bone, C.gold, C.ember) }

do -- a stout ram that grew a roof
	local l = {
		p("Body", "Ball", { 0, 0, 0 }, { 4.4, 4, 7.4 }, C.clay, "Slate", { style = "body" }),
		p("Shell", "Ball", { 0, 1, 0.5 }, { 5, 3.6, 7.2 }, C.brick, "ClayRoofTiles", { style = "tiles" }),
		p(
			"Head",
			"Ball",
			{ 0, 0.9, -4.6 },
			{ 2.4, 2.6, 3 },
			C.clay,
			"Slate",
			{ style = "muzzle", anim = "head", hinge = { 0, 0.6, -3.2 } }
		),
		p(
			"Chimney",
			"Cylinder",
			{ 0, 3.4, 1.8 },
			{ 1.4, 1.6, 1.4 },
			C.soot,
			"Brick",
			{ style = "pot", light = 8 }
		),
	}
	pair(
		l,
		"Horn",
		"Ball",
		{ 1.7, 1.6, -4.4 },
		{ 1.2, 2.4, 2.4 },
		C.bone,
		"Limestone",
		{ style = "horn", anim = "head", hinge = { 0, 0.6, -3.2 } }
	)
	pair(
		l,
		"FrontLeg",
		"Cylinder",
		{ 1.3, -2.8, -2.2 },
		{ 1.2, 2.8, 1.2 },
		C.soot,
		"Slate",
		{ style = "leg", anim = "leg", hinge = { 1.3, -1.4, -2.2 }, phase = 0 }
	)
	pair(
		l,
		"BackLeg",
		"Cylinder",
		{ 1.3, -2.8, 2.4 },
		{ 1.2, 2.8, 1.2 },
		C.soot,
		"Slate",
		{ style = "leg", anim = "leg", hinge = { 1.3, -1.4, 2.4 }, phase = 0.5 }
	)
	Models.Creatures.kilnram = { ground = 4.2, parts = l }
end

do -- frilled newt with a lamp on its tail
	local l = {
		p("Body", "Ball", { 0, 0, 0 }, { 3.6, 2.8, 8 }, C.rose, "SmoothPlastic", { style = "body" }),
		p(
			"Head",
			"Ball",
			{ 0, 0.3, -4.8 },
			{ 4, 2.6, 3.8 },
			C.rose,
			"SmoothPlastic",
			{ style = "muzzle", anim = "head", hinge = { 0, 0, -3.4 } }
		),
		p(
			"Tail",
			"Block",
			{ 0, 0.2, 6.8 },
			{ 0.6, 3, 7 },
			C.plum,
			"SmoothPlastic",
			{ style = "tailfin", anim = "tail", hinge = { 0, 0, 3.6 } }
		),
		p(
			"Wick",
			"Ball",
			{ 0, 0.4, 10.8 },
			{ 1.3, 1.3, 1.3 },
			C.ember,
			"Neon",
			{ anim = "tail", hinge = { 0, 0, 3.6 }, light = 16 }
		),
	}
	pair(
		l,
		"Frill",
		"Block",
		{ 2.7, 1.1, -3.8 },
		{ 2.2, 2.4, 0.4 },
		C.plum,
		"Fabric",
		{ style = "feather", rot = { 0, -30, -20 }, anim = "fin", hinge = { 1.6, 0.4, -3.8 }, phase = 0 }
	)
	pair(
		l,
		"Paddle",
		"Block",
		{ 2.7, -0.7, -1.4 },
		{ 2.8, 0.4, 1.6 },
		C.rose,
		"SmoothPlastic",
		{ style = "paddle", anim = "fin", hinge = { 1.5, -0.6, -1.4 }, phase = 0.2 }
	)
	pair(
		l,
		"HindPaddle",
		"Block",
		{ 2.4, -0.7, 2.6 },
		{ 2.4, 0.4, 1.4 },
		C.rose,
		"SmoothPlastic",
		{ style = "paddle", anim = "fin", hinge = { 1.3, -0.6, 2.6 }, phase = 0.4 }
	)
	Models.Creatures.brinewick = { ground = 2, parts = l }
end

do -- a snail whose shell is somebody's old cottage
	Models.Creatures.snailhouse = {
		ground = 3,
		parts = {
			p("Foot", "Ball", { 0, -1.6, 0 }, { 5, 2.8, 13 }, C.celadon, "SmoothPlastic", { style = "body" }),
			p(
				"Neck",
				"Ball",
				{ 0, 0.6, -6 },
				{ 2.6, 4.6, 3 },
				C.celadon,
				"SmoothPlastic",
				{ style = "body", anim = "head", hinge = { 0, -1.4, -5 } }
			),
			p(
				"Shell",
				"Ball",
				{ 0, 3.6, 1.4 },
				{ 6.4, 8.4, 8.4 },
				C.ochre,
				"Limestone",
				{ style = "spiral" }
			),
			p(
				"Door",
				"Cylinder",
				{ 0, 2.4, -2.9 },
				{ 2.2, 0.4, 2.2 },
				C.wood,
				"Wood",
				{ rot = { 90, 0, 0 } }
			),
			p("Lamp", "Ball", { 0, 5.4, -3 }, { 0.8, 0.8, 0.8 }, C.ember, "Neon", { light = 12 }),
			p(
				"EyeL",
				"Ball",
				{ -0.9, 3.6, -7 },
				{ 0.8, 0.8, 0.8 },
				C.ink,
				"Glass",
				{ anim = "head", hinge = { 0, -1.4, -5 } }
			),
			p(
				"EyeR",
				"Ball",
				{ 0.9, 3.6, -7 },
				{ 0.8, 0.8, 0.8 },
				C.ink,
				"Glass",
				{ anim = "head", hinge = { 0, -1.4, -5 } }
			),
		},
	}
end

local function crab(shell: { number }, s: number): { Part }
	local l = {
		p(
			"Carapace",
			"Ball",
			{ 0, 0.4 * s, 0 },
			{ 6 * s, 2.8 * s, 4.6 * s },
			shell,
			"Basalt",
			{ style = "slag" }
		),
		p(
			"Glow",
			"Ball",
			{ 0, -0.2 * s, 0 },
			{ 5.4 * s, 1.8 * s, 4.2 * s },
			C.ember,
			"Neon",
			{ light = 10 * s }
		),
	}
	pair(
		l,
		"Eye",
		"Ball",
		{ 0.8 * s, 1.6 * s, -2.2 * s },
		{ 0.5 * s, 0.9 * s, 0.5 * s },
		C.bone,
		"SmoothPlastic",
		{}
	)
	pair(
		l,
		"Claw",
		"Ball",
		{ 3 * s, 0, -3 * s },
		{ 2 * s, 1.5 * s, 3 * s },
		shell,
		"Basalt",
		{ style = "claw", anim = "claw", hinge = { 2.4 * s, 0, -1.4 * s }, phase = 0 }
	)
	for i = 1, 3 do
		pair(
			l,
			"Leg" .. i,
			"Block",
			{ 3.6 * s, -0.9 * s, (i - 2) * 1.4 * s },
			{ 2.6 * s, 0.5 * s, 0.5 * s },
			C.soot,
			"Slate",
			{
				style = "leg",
				rot = { 0, 0, -35 },
				anim = "leg",
				hinge = { 2.4 * s, 0, (i - 2) * 1.4 * s },
				phase = i * 0.33,
			}
		)
	end
	return l
end
Models.Creatures.clinkercrab = { ground = 2, parts = crab(C.soot, 1) }
Models.Creatures.slagmatron = { ground = 7, parts = crab(C.plum, 3.6) }

do -- bad-tempered, ember-throated, hunts in groups
	local l = {
		p("Body", "Ball", { 0, 0, 0.4 }, { 2.2, 2.2, 4 }, C.soot, "Fabric", { style = "fluff" }),
		p(
			"Neck",
			"Cylinder",
			{ 0, 2, -1.8 },
			{ 0.8, 3, 0.8 },
			C.ember,
			"Neon",
			{ style = "neck", anim = "head", hinge = { 0, 0.6, -1.4 }, light = 6 }
		),
		p(
			"Head",
			"Ball",
			{ 0, 3.6, -2.1 },
			{ 1.2, 1.2, 1.6 },
			C.soot,
			"Fabric",
			{ anim = "head", hinge = { 0, 0.6, -1.4 } }
		),
		p(
			"Beak",
			"Wedge",
			{ 0, 3.4, -3.3 },
			{ 0.7, 0.5, 1.2 },
			C.ochre,
			"SmoothPlastic",
			{ style = "beak", anim = "head", hinge = { 0, 0.6, -1.4 } }
		),
	}
	pair(
		l,
		"Wing",
		"Block",
		{ 1.4, 0.3, 0.6 },
		{ 0.5, 1.6, 3.2 },
		C.ink,
		"Fabric",
		{ style = "feather", anim = "fin", hinge = { 1, 0.9, 0.2 }, phase = 0 }
	)
	pair(
		l,
		"Leg",
		"Block",
		{ 0.6, -1.7, 0.4 },
		{ 0.4, 1.8, 0.8 },
		C.ochre,
		"SmoothPlastic",
		{ style = "leg", anim = "leg", hinge = { 0.6, -0.9, 0.4 }, phase = 0 }
	)
	Models.Creatures.flintgoose = { ground = 2.6, parts = l }
end

do -- a rolling seed-burr with a boar's opinion of visitors
	local l = {
		p("Burr", "Ball", { 0, 0.2, 0 }, { 3.8, 3.4, 4.4 }, C.wood, "LeafyGrass", { style = "burr" }),
		p(
			"Snout",
			"Cylinder",
			{ 0, -0.2, -2.5 },
			{ 1.3, 1.2, 1.3 },
			C.clay,
			"SmoothPlastic",
			{ rot = { 90, 0, 0 }, style = "muzzle", anim = "head", hinge = { 0, 0, -1.8 } }
		),
	}
	pair(l, "Tusk", "Wedge", { 0.8, 0.1, -2.9 }, { 0.3, 0.9, 0.5 }, C.bone, "Limestone", { style = "beak" })
	pair(
		l,
		"FrontLeg",
		"Cylinder",
		{ 0.9, -1.7, -1 },
		{ 0.7, 1.4, 0.7 },
		C.ink,
		"Wood",
		{ style = "leg", anim = "leg", hinge = { 0.9, -1, -1 }, phase = 0 }
	)
	pair(
		l,
		"BackLeg",
		"Cylinder",
		{ 0.9, -1.7, 1.1 },
		{ 0.7, 1.4, 0.7 },
		C.ink,
		"Wood",
		{ style = "leg", anim = "leg", hinge = { 0.9, -1, 1.1 }, phase = 0.5 }
	)
	Models.Creatures.burrhog = { ground = 2.4, parts = l }
end

do -- wading bird of blown glass
	local l = {
		p("Body", "Ball", { 0, 0, 0 }, { 2.4, 2.4, 4.8 }, C.glass, "Glass", { style = "body", light = 6 }),
		p(
			"Neck",
			"Cylinder",
			{ 0, 2.4, -2.2 },
			{ 0.6, 4, 0.6 },
			C.glass,
			"Glass",
			{ style = "neck", anim = "head", hinge = { 0, 0.6, -1.8 } }
		),
		p(
			"Beak",
			"Wedge",
			{ 0, 4.3, -3.9 },
			{ 0.6, 0.6, 3.4 },
			C.teal,
			"Glass",
			{ style = "beak", anim = "head", hinge = { 0, 0.6, -1.8 } }
		),
	}
	pair(
		l,
		"Wing",
		"Block",
		{ 1.5, 0.4, 0.4 },
		{ 0.4, 1.8, 4 },
		C.teal,
		"Glass",
		{ style = "feather", anim = "fin", hinge = { 1, 1, 0 }, phase = 0 }
	)
	pair(
		l,
		"Leg",
		"Cylinder",
		{ 0.6, -3.2, 0.2 },
		{ 0.3, 4.4, 0.3 },
		C.ink,
		"SmoothPlastic",
		{ style = "leg", anim = "leg", hinge = { 0.6, -1, 0.2 }, phase = 0 }
	)
	Models.Creatures.glassheron = { ground = 5.4, parts = l }
end

do -- a kite that slipped its string and learned to bite
	local l = {
		p(
			"Sail",
			"Block",
			{ 0, 0, 0 },
			{ 7.4, 0.3, 7.4 },
			C.plum,
			"Fabric",
			{ rot = { 0, 45, 0 }, style = "sail" }
		),
		p("Spine", "Block", { 0, 0.3, 0 }, { 0.4, 0.4, 10 }, C.bone, "Wood", {}),
		p("Eye", "Ball", { 0, 0.4, -3 }, { 1.4, 0.8, 1.4 }, C.gold, "Neon", { light = 8 }),
	}
	for i = 1, 4 do
		table.insert(
			l,
			p(
				"Ribbon" .. i,
				"Block",
				{ 0, -0.1 * i, 5 + i * 2.2 },
				{ 1.4 - i * 0.2, 0.15, 2.2 },
				if i % 2 == 0 then C.gold else C.rust,
				"Fabric",
				{ anim = "tail", hinge = { 0, 0, 4.4 }, phase = i * 0.08 }
			)
		)
	end
	Models.Creatures.stringless = { ground = 2, parts = l }
end

do
	local l = {
		p(
			"Head",
			"Ball",
			{ 0, 0, -4 },
			{ 1.8, 2, 3.4 },
			C.teal,
			"SmoothPlastic",
			{ style = "muzzle", anim = "head", hinge = { 0, 0, -2.6 } }
		),
		p(
			"Lure",
			"Ball",
			{ 0, 1.8, -5 },
			{ 0.6, 0.6, 0.6 },
			C.ember,
			"Neon",
			{ anim = "head", hinge = { 0, 0, -2.6 }, light = 8 }
		),
	}
	for i = 0, 4 do
		table.insert(
			l,
			p(
				"Coil" .. i,
				"Ball",
				{ 0, 0, -1.8 + i * 2.2 },
				{ 1.7 - i * 0.22, 2 - i * 0.26, 3 },
				if i % 2 == 0 then C.teal else C.ink,
				"SmoothPlastic",
				{ anim = "tail", hinge = { 0, 0, -3 + i * 0.6 }, phase = i * 0.14 }
			)
		)
	end
	Models.Creatures.ribboneel = { ground = 1.4, parts = l }
end

local function husk(s: number, body: { number }, warden: boolean): { Part }
	local l = {
		p(
			"Torso",
			"Ball",
			{ 0, 0.6 * s, 0 },
			{ 2.6 * s, 3 * s, 1.8 * s },
			body,
			"Slate",
			{ style = if warden then "bricks" else "lump" }
		),
		p(
			"Head",
			"Ball",
			{ 0, 2.7 * s, -0.1 * s },
			{ 1.5 * s, 1.7 * s, 1.4 * s },
			body,
			"Slate",
			{ style = "lump", anim = "head", hinge = { 0, 1.9 * s, 0 } }
		),
		p(
			"Hollow",
			"Ball",
			{ 0, 0.7 * s, -0.75 * s },
			{ 1 * s, 1.2 * s, 0.5 * s },
			C.ember,
			"Neon",
			{ light = 7 * s }
		),
	}
	pair(
		l,
		"Arm",
		"Cylinder",
		{ 1.7 * s, 0.2 * s, 0 },
		{ 0.8 * s, 3.2 * s, 0.8 * s },
		body,
		"Slate",
		{ style = "limb", anim = "claw", hinge = { 1.5 * s, 1.6 * s, 0 }, phase = 0 }
	)
	pair(
		l,
		"Leg",
		"Cylinder",
		{ 0.7 * s, -1.9 * s, 0 },
		{ 0.9 * s, 2.2 * s, 0.9 * s },
		body,
		"Slate",
		{ style = "limb", anim = "leg", hinge = { 0.7 * s, -0.8 * s, 0 }, phase = 0 }
	)
	if warden then
		table.insert(
			l,
			p(
				"Door",
				"Cylinder",
				{ 0, 0.7 * s, -1 * s },
				{ 1.7 * s, 0.3 * s, 1.7 * s },
				C.soot,
				"Metal",
				{ rot = { 90, 0, 0 } }
			)
		)
		table.insert(
			l,
			p(
				"Crown",
				"Cylinder",
				{ 0, 3.9 * s, 0 },
				{ 1.1 * s, 1.2 * s, 1.1 * s },
				C.brick,
				"Brick",
				{ style = "pot", light = 30, anim = "head", hinge = { 0, 1.9 * s, 0 } }
			)
		)
	end
	return l
end
Models.Creatures.unfired = { ground = 3, parts = husk(1, C.raw, false) }
Models.Creatures.warden = { ground = 18, parts = husk(6, C.brick, true) }

-- The unfinished child. Not a wild creature: drawn by Controllers/Company.
do
	local l: { Part } = {
		p("Torso", "Ball", { 0, -0.15, 0 }, { 1.1, 1.3, 1 }, C.bone, "SmoothPlastic"),
		p(
			"Head",
			"Ball",
			{ 0, 0.95, 0 },
			{ 1.3, 1.2, 1.2 },
			C.bone,
			"SmoothPlastic",
			{ anim = "head", hinge = { 0, 0.45, 0 } }
		),
		p(
			"Hat",
			"Cylinder",
			{ 0, 1.45, 0 },
			{ 1.4, 0.3, 1.4 },
			C.clay,
			"SmoothPlastic",
			{ anim = "head", hinge = { 0, 0.45, 0 } }
		),
		p("Shawl", "Cylinder", { 0, 0.3, 0 }, { 1.2, 0.4, 1.1 }, C.rust, "Fabric"),
	}
	pair(
		l,
		"Arm",
		"Ball",
		{ 0.55, 0, 0 },
		{ 0.25, 0.7, 0.25 },
		C.bone,
		"SmoothPlastic",
		{ anim = "claw", hinge = { 0.42, 0.24, 0 }, phase = 0 }
	)
	pair(
		l,
		"Leg",
		"Ball",
		{ 0.25, -0.85, 0 },
		{ 0.36, 0.7, 0.4 },
		C.bone,
		"SmoothPlastic",
		{ anim = "leg", hinge = { 0.23, -0.6, 0 }, phase = 0 }
	)
	Models.Creatures.nib = { ground = 1.17, parts = l }
end

-- Props ---------------------------------------------------------------------
local P = Models.Props

local function paperTree(leafOne: { number }, leafTwo: { number }): { Part }
	return {
		p("Trunk", "Cylinder", { 0, 11, 0 }, { 2.6, 22, 2.6 }, C.bark, "Wood", { style = "trunk" }),
		p(
			"RootA",
			"Wedge",
			{ 1.6, 1.2, 0 },
			{ 1.4, 3, 4 },
			C.bark,
			"Wood",
			{ rot = { 0, 90, 0 }, style = "root" }
		),
		p(
			"RootB",
			"Wedge",
			{ -1.4, 1, 1 },
			{ 1.4, 2.6, 4 },
			C.bark,
			"Wood",
			{ rot = { 0, 215, 0 }, style = "root" }
		),
		p("CrownA", "Ball", { 0, 24, 0 }, { 17, 7, 17 }, leafOne, "Cardboard", { style = "canopy" }),
		p("CrownB", "Ball", { 4, 19, 3 }, { 11, 5, 11 }, leafTwo, "Cardboard", { style = "canopy" }),
		p("CrownC", "Ball", { -4, 28, -2 }, { 11, 5, 11 }, leafTwo, "Cardboard", { style = "canopy" }),
	}
end
P.papertree = { ground = 0, parts = paperTree(C.leafA, C.leafB) }
P.papertree2 = { ground = 0, parts = paperTree(C.leafB, C.cream) }
P.mossoak = {
	ground = 0,
	parts = {
		p("Trunk", "Cylinder", { 0, 9, 0 }, { 3, 18, 3 }, C.wood, "Wood", { style = "trunk" }),
		p("CrownA", "Ball", { 0, 21, 0 }, { 23, 12, 23 }, C.mossA, "Grass", { style = "canopy" }),
		p("CrownB", "Ball", { 7, 16, 4 }, { 14, 9, 14 }, C.mossB, "Grass", { style = "canopy" }),
		p("CrownC", "Ball", { -6, 17, -5 }, { 15, 9, 15 }, C.mossB, "Grass", { style = "canopy" }),
		p("CrownD", "Ball", { -1, 27, 2 }, { 14, 8, 14 }, C.mossC, "Grass", { style = "canopy" }),
	},
}
P.lampcap = { -- light trees of the grove
	ground = 0,
	parts = {
		p("Trunk", "Cylinder", { 0, 19, 0 }, { 3.4, 38, 3.4 }, C.plum, "Wood", { style = "trunk" }),
		p("Flare", "Cylinder", { 0, 1.4, 0 }, { 7, 3, 7 }, C.plum, "Wood", { style = "root" }),
		p("Cap", "Ball", { 0, 40, 0 }, { 42, 13, 42 }, C.violet, "Fabric", { style = "canopy" }),
		p(
			"Under",
			"Cylinder",
			{ 0, 37.4, 0 },
			{ 31, 0.6, 31 },
			C.lamp,
			"Neon",
			{ style = "cold", light = 46 }
		),
		p("StrandA", "Cylinder", { 11, 31, 3 }, { 0.5, 13, 0.5 }, C.lamp, "Neon", { style = "cold" }),
		p("StrandB", "Cylinder", { -8, 30, 8 }, { 0.5, 15, 0.5 }, C.lamp, "Neon", { style = "cold" }),
		p("StrandC", "Cylinder", { -4, 32, -12 }, { 0.5, 11, 0.5 }, C.lamp, "Neon", { style = "cold" }),
		p("BeadA", "Ball", { 11, 24.4, 3 }, { 1.8, 1.8, 1.8 }, C.lamp, "Neon", { style = "cold" }),
		p("BeadB", "Ball", { -8, 22.4, 8 }, { 1.8, 1.8, 1.8 }, C.lamp, "Neon", { style = "cold" }),
		p("BeadC", "Ball", { -4, 26.4, -12 }, { 1.8, 1.8, 1.8 }, C.lamp, "Neon", { style = "cold" }),
	},
}
P.lampbud = {
	ground = 0,
	parts = {
		p("StemA", "Cylinder", { 0, 1.6, 0 }, { 0.6, 3.2, 0.6 }, C.plum, "Fabric", {}),
		p("CapA", "Ball", { 0, 3.6, 0 }, { 4.4, 1.8, 4.4 }, C.lamp, "Neon", { style = "cold", light = 14 }),
		p("StemB", "Cylinder", { 2.4, 1, 1 }, { 0.5, 2, 0.5 }, C.plum, "Fabric", {}),
		p("CapB", "Ball", { 2.4, 2.2, 1 }, { 2.8, 1.2, 2.8 }, C.violet, "Neon", { style = "cold" }),
	},
}
-- Undergrowth: leaves lean out of one root in a ring.
local function leaves(
	count: number,
	length: number,
	width: number,
	lean: number,
	tint: { any },
	rib: { number }?
): { Part }
	local parts = {}
	for i = 0, count - 1 do
		local turn = i * 360 / count + (i % 2) * 14
		local tilt = lean + (i % 3) * 9
		local a, t = math.rad(turn), math.rad(tilt)
		local out, up = math.sin(t) * length / 2, math.cos(t) * length / 2
		local at = { math.sin(a) * out, up, math.cos(a) * out }
		local color = tint[i % #tint + 1]
		local rot = { tilt, turn, 0 }
		table.insert(
			parts,
			p(
				"Leaf" .. i,
				"Ball",
				at,
				{ width, length, width * 0.14 },
				color,
				"Grass",
				{ rot = rot, style = "feather" }
			)
		)
		if rib then
			table.insert(
				parts,
				p(
					"Rib" .. i,
					"Cylinder",
					at,
					{ width * 0.1, length * 0.96, width * 0.2 },
					rib,
					"Fabric",
					{ rot = rot, style = "feather" }
				)
			)
		end
	end
	return parts
end
P.fern = { ground = 0, parts = leaves(7, 4.6, 1.9, 26, { C.mossB, C.mossC }) }
P.meadow = { ground = 0, parts = leaves(9, 2.6, 0.4, 12, { C.mossB, C.mossC }) }
P.broadleaf = { ground = 0, parts = leaves(6, 15, 5, 26, { C.mossA, C.jade, C.mossB }, C.rose) }
P.spirebloom = {
	ground = 0,
	parts = {
		p("Stem", "Cylinder", { 0, 4, 0 }, { 0.5, 8, 0.5 }, C.jade, "Fabric", { style = "feather" }),
		p("BloomA", "Ball", { 0, 8.6, 0 }, { 2.4, 4.4, 2.4 }, C.bloom, "Fabric", { style = "feather" }),
		p("BloomB", "Ball", { 0, 5.4, 0 }, { 3.4, 1.4, 3.4 }, C.violet, "Fabric", { style = "feather" }),
		p("Heart", "Ball", { 0, 11, 0 }, { 0.9, 0.9, 0.9 }, C.lamp, "Neon", { style = "cold", light = 10 }),
	},
}
local function giant(): { Part }
	local parts = {
		p("Trunk", "Cylinder", { 0, 36, 0 }, { 10, 72, 10 }, C.wood, "Wood", { style = "trunk" }),
		p("Moss", "Cylinder", { 0, 13, 0 }, { 10.8, 26, 10.8 }, C.mossA, "Grass", { style = "trunk" }),
		p("Shelf", "Ball", { 5, 30, 3 }, { 12, 2.4, 12 }, C.ochre, "Fabric", { style = "canopy" }),
		p("CrownA", "Ball", { 0, 76, 0 }, { 62, 20, 62 }, C.mossA, "Grass", { style = "canopy" }),
		p("CrownB", "Ball", { 20, 64, 10 }, { 36, 14, 36 }, C.mossB, "Grass", { style = "canopy" }),
		p("CrownC", "Ball", { -18, 66, -14 }, { 38, 14, 38 }, C.mossB, "Grass", { style = "canopy" }),
		p("CrownD", "Ball", { 2, 87, -4 }, { 38, 14, 38 }, C.mossC, "Grass", { style = "canopy" }),
	}
	for i = 0, 4 do
		local a = math.rad(i * 72 + 10)
		table.insert(
			parts,
			p(
				"Root" .. i,
				"Wedge",
				{ math.sin(a) * 9, 5, math.cos(a) * 9 },
				{ 3, 13, 14 },
				C.wood,
				"Wood",
				{ rot = { 0, i * 72 + 190, 0 }, style = "root" }
			)
		)
	end
	for i = 0, 6 do
		local a, long = math.rad(i * 51), 18 + (i * 7 % 5) * 5
		local at = { math.sin(a) * (14 + i % 3 * 6), 66 - long / 2, math.cos(a) * (14 + i % 3 * 6) }
		table.insert(
			parts,
			p("Vine" .. i, "Cylinder", at, { 0.5, long, 0.5 }, C.jade, "Grass", { style = "feather" })
		)
	end
	return parts
end
P.greatmoss = { ground = 0, parts = giant() }
P.fallrock = {
	ground = 0,
	parts = {
		p("RockA", "Ball", { 0, 1.4, 0 }, { 8, 7, 9 }, C.slate, "Slate", { style = "slag" }),
		p("RockB", "Ball", { 2.6, 0.6, 4 }, { 5, 4, 5 }, C.slate, "Slate", { style = "slag" }),
	},
}
local function raft(roofed: boolean): { Part }
	local parts = {
		p("Deck", "Cylinder", { 0, 0, 0 }, { 30, 0.8, 30 }, C.straw, "WoodPlanks", {}),
		p("Rim", "Cylinder", { 0, -0.7, 0 }, { 31, 0.8, 31 }, C.wood, "Wood", {}),
		p("Lamp", "Ball", { 11, 5.4, 5 }, { 2, 2.4, 2 }, C.ember, "Neon", { light = 30 }),
		p("LampPost", "Cylinder", { 11, 2.4, 5 }, { 0.5, 5, 0.5 }, C.wood, "Wood", {}),
	}
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		local at = { math.cos(a) * 12, -10, math.sin(a) * 12 }
		table.insert(parts, p("Stilt" .. i, "Cylinder", at, { 1.4, 20, 1.4 }, C.wood, "Wood", {}))
	end
	if roofed then
		table.insert(parts, p("Wall", "Cylinder", { -3, 3.6, -2 }, { 14, 7, 14 }, C.bone, "Fabric", {}))
		table.insert(
			parts,
			p("Mouth", "Block", { 2.4, 2.9, 2.6 }, { 4.6, 5, 4 }, C.ink, "Slate", { rot = { 0, 45, 0 } })
		)
		table.insert(
			parts,
			p("Roof", "Ball", { -3, 8, -2 }, { 20, 8, 20 }, C.teal, "Fabric", { style = "canopy" })
		)
		table.insert(
			parts,
			p("Band", "Cylinder", { -3, 7, -2 }, { 14.6, 0.5, 14.6 }, C.gold, "SmoothPlastic", {})
		)
	else
		table.insert(parts, p("Boat", "Ball", { -5, 1.8, -4 }, { 5, 3.4, 13 }, C.wood, "Wood", {}))
		table.insert(parts, p("Mast", "Cylinder", { -5, 8, -4 }, { 0.5, 14, 0.5 }, C.wood, "Wood", {}))
		table.insert(
			parts,
			p("Sail", "Wedge", { -5, 9, -1 }, { 0.3, 9, 6 }, C.bone, "Fabric", { style = "sail" })
		)
	end
	return parts
end
P.raft = { ground = 0, parts = raft(true) }
P.openraft = { ground = 0, parts = raft(false) }
P.elderpaper = {
	ground = 0,
	parts = {
		p("Trunk", "Cylinder", { 0, 34, 0 }, { 15, 68, 15 }, C.bark, "Wood", { style = "trunk" }),
		p(
			"RootA",
			"Wedge",
			{ 9, 5, 0 },
			{ 6, 12, 18 },
			C.bark,
			"Wood",
			{ rot = { 0, 90, 0 }, style = "root" }
		),
		p(
			"RootB",
			"Wedge",
			{ -8, 5, 5 },
			{ 6, 11, 17 },
			C.bark,
			"Wood",
			{ rot = { 0, 235, 0 }, style = "root" }
		),
		p(
			"RootC",
			"Wedge",
			{ 0, 5, -9 },
			{ 6, 12, 17 },
			C.bark,
			"Wood",
			{ rot = { 0, 180, 0 }, style = "root" }
		),
		p("CrownA", "Ball", { 0, 74, 0 }, { 78, 24, 78 }, C.leafA, "Cardboard", { style = "canopy" }),
		p("CrownB", "Ball", { 18, 60, 12 }, { 44, 16, 44 }, C.leafB, "Cardboard", { style = "canopy" }),
		p("CrownC", "Ball", { -20, 62, -10 }, { 42, 16, 42 }, C.cream, "Cardboard", { style = "canopy" }),
	},
}
P.lanternbush = {
	ground = 0,
	parts = {
		p(
			"Leaves",
			"Ball",
			{ 0, 1.2, 0 },
			{ 4.4, 3, 4.4 },
			{ 122, 116, 62 },
			"Cardboard",
			{ style = "canopy" }
		),
		p("FruitA", "Ball", { 1.3, 2.3, 0.6 }, { 0.8, 1, 0.8 }, C.ember, "Neon", { light = 9 }),
		p("FruitB", "Ball", { -1.1, 2, -1 }, { 0.7, 0.9, 0.7 }, C.gold, "Neon", {}),
	},
}
P.reedclump = {
	ground = 0,
	parts = {
		p("ReedA", "Cylinder", { 0, 2.6, 0 }, { 0.28, 5.2, 0.28 }, C.straw, "Fabric", { rot = { 4, 0, 3 } }),
		p(
			"ReedB",
			"Cylinder",
			{ 0.7, 2, 0.3 },
			{ 0.26, 4.2, 0.26 },
			C.ochre,
			"Fabric",
			{ rot = { 10, 0, -12 } }
		),
		p(
			"ReedC",
			"Cylinder",
			{ -0.6, 2.2, 0.4 },
			{ 0.26, 4.6, 0.26 },
			C.straw,
			"Fabric",
			{ rot = { 8, 0, 11 } }
		),
		p(
			"ReedD",
			"Cylinder",
			{ 0.1, 1.8, -0.7 },
			{ 0.26, 3.8, 0.26 },
			C.celadon,
			"Fabric",
			{ rot = { -13, 0, 2 } }
		),
		p("Plume", "Ball", { -0.15, 5.5, 0.2 }, { 0.55, 1.5, 0.55 }, C.rust, "Fabric", { style = "feather" }),
	},
}
P.baskethouse = {
	ground = 0,
	parts = {
		p("Floor", "Cylinder", { 0, 0.6, 0 }, { 20, 1.2, 20 }, C.wood, "WoodPlanks", {}),
		p("Wall", "Cylinder", { 0, 6.2, 2 }, { 17, 10, 14 }, C.straw, "Fabric", { style = "weave" }),
		p("Rim", "Cylinder", { 0, 11.4, 1.6 }, { 19, 0.9, 16 }, C.rust, "Fabric", { style = "weave" }),
		p("Roof", "Ball", { 0, 11.6, 1.6 }, { 20, 9, 17 }, C.ochre, "Fabric", { style = "weave" }),
		p("Door", "Block", { 0, 4.2, -5 }, { 4.4, 6.6, 1.2 }, C.ink, "Wood", { style = "door" }),
		p("Lamp", "Ball", { 3.4, 7.6, -5.6 }, { 1.1, 1.5, 1.1 }, C.ember, "Neon", { light = 18 }),
	},
}
P.kilnhouse = {
	ground = 0,
	parts = {
		p("Base", "Cylinder", { 0, 1, 0 }, { 24, 2, 24 }, C.soot, "Basalt", {}),
		p("Dome", "Ball", { 0, 4, 0 }, { 20, 22, 20 }, C.brick, "Brick", { style = "bricks" }),
		p("Flue", "Cylinder", { 0, 17, 0 }, { 5, 8, 5 }, C.soot, "Brick", { style = "pot" }),
		p("Mouth", "Cylinder", { 0, 5, -9.4 }, { 6.6, 1.6, 6.6 }, C.ink, "Metal", { rot = { 90, 0, 0 } }),
		p(
			"Glow",
			"Cylinder",
			{ 0, 5, -10 },
			{ 5, 0.8, 5 },
			C.ember,
			"Neon",
			{ rot = { 90, 0, 0 }, light = 26 }
		),
		p("Awning", "Wedge", { 0, 9.8, -12 }, { 10, 1.6, 6 }, C.rust, "Fabric", { style = "sail" }),
	},
}
P.watchkiln = {
	ground = 0,
	parts = {
		p("Shaft", "Cylinder", { 0, 20, 0 }, { 11, 40, 11 }, C.brick, "Brick", { style = "taper" }),
		p("Deck", "Cylinder", { 0, 35, 0 }, { 19, 1.2, 19 }, C.wood, "WoodPlanks", {}),
		p("Lip", "Cylinder", { 0, 41, 0 }, { 9, 3, 9 }, C.soot, "Basalt", { style = "pot" }),
		p("Fire", "Ball", { 0, 42.6, 0 }, { 5, 4, 5 }, C.ember, "Neon", { light = 50 }),
	},
}
P.hullhouse = { -- an upturned boat on stilts
	ground = 0,
	parts = {
		p("Deck", "Block", { 0, 5, 0 }, { 18, 1, 28 }, C.wood, "WoodPlanks", {}),
		p("Hull", "Ball", { 0, 7, 0 }, { 15, 17, 27 }, C.teal, "WoodPlanks", { style = "hull" }),
		p("Keel", "Block", { 0, 15.6, 0 }, { 0.9, 1.4, 21 }, C.bone, "Wood", {}),
		p("StiltA", "Cylinder", { 7, -4, 11 }, { 1.4, 18, 1.4 }, C.wood, "Wood", {}),
		p("StiltB", "Cylinder", { -7, -4, 11 }, { 1.4, 18, 1.4 }, C.wood, "Wood", {}),
		p("StiltC", "Cylinder", { 7, -4, -11 }, { 1.4, 18, 1.4 }, C.wood, "Wood", {}),
		p("StiltD", "Cylinder", { -7, -4, -11 }, { 1.4, 18, 1.4 }, C.wood, "Wood", {}),
		p("Lamp", "Ball", { 0, 9.4, -13.8 }, { 1.4, 1.4, 1.4 }, C.gold, "Neon", { light = 20 }),
	},
}
P.glassshard = {
	ground = 0,
	parts = {
		p(
			"ShardA",
			"Wedge",
			{ 0, 5, 0 },
			{ 2.4, 12, 3 },
			C.glass,
			"Glass",
			{ rot = { 6, 20, 8 }, style = "crystal" }
		),
		p(
			"ShardB",
			"Wedge",
			{ 2, 3, 1.4 },
			{ 1.8, 8, 2.2 },
			C.teal,
			"Glass",
			{ rot = { -10, 130, -14 }, style = "crystal" }
		),
		p(
			"ShardC",
			"Wedge",
			{ -2, 2.4, -1 },
			{ 1.6, 6, 2 },
			C.glass,
			"Glass",
			{ rot = { 12, 240, 16 }, style = "crystal" }
		),
	},
}
P.slagrock = {
	ground = 0,
	parts = {
		p("RockA", "Ball", { 0, 2, 0 }, { 9, 7, 8 }, C.soot, "Basalt", { style = "slag" }),
		p("RockB", "Ball", { 4, 1, 3 }, { 5, 4, 6 }, C.soot, "Basalt", { style = "slag" }),
		p("Vein", "Ball", { 0.6, 1.8, -0.6 }, { 8.4, 5, 7.6 }, C.ember, "Neon", {}),
	},
}
P.saltfan = {
	ground = 0,
	parts = {
		p("FanA", "Block", { 0, 3.6, 0 }, { 6.4, 7, 0.5 }, C.rose, "Limestone", { style = "fan" }),
		p(
			"FanB",
			"Block",
			{ 1.4, 2.6, 1.8 },
			{ 4.8, 5, 0.5 },
			C.plum,
			"Limestone",
			{ rot = { 0, 55, 0 }, style = "fan" }
		),
	},
}
P.windkite = {
	ground = 0,
	parts = {
		p("Mast", "Cylinder", { 0, 15, 0 }, { 1, 30, 1 }, C.wood, "Wood", {}),
		p(
			"Sail",
			"Block",
			{ 0, 27, 4 },
			{ 11, 0.3, 11 },
			C.rust,
			"Fabric",
			{ rot = { 35, 45, 0 }, style = "sail" }
		),
		p("Tail", "Block", { 0, 21, 11 }, { 1.4, 0.2, 8 }, C.gold, "Fabric", { rot = { 40, 0, 0 } }),
	},
}
P.bell = {
	ground = 0,
	parts = {
		p("PostA", "Block", { -9, 11, 0 }, { 2, 22, 2 }, C.wood, "Wood", {}),
		p("PostB", "Block", { 9, 11, 0 }, { 2, 22, 2 }, C.wood, "Wood", {}),
		p("Beam", "Block", { 0, 22.6, 0 }, { 24, 2, 3 }, C.wood, "Wood", {}),
		p("Bell", "Ball", { 0, 14, 0 }, { 11, 13, 11 }, C.celadon, "Marble", { style = "bell" }),
		p("Clapper", "Ball", { 0, 7.4, 0 }, { 2, 2.6, 2 }, C.gold, "Metal", {}),
	},
}
P.stall = {
	ground = 0,
	parts = {
		p("Counter", "Block", { 0, 1.8, 0 }, { 9, 3.6, 3 }, C.wood, "WoodPlanks", {}),
		p("PoleA", "Block", { -4.4, 4.6, 2 }, { 0.5, 9.2, 0.5 }, C.wood, "Wood", {}),
		p("PoleB", "Block", { 4.4, 4.6, 2 }, { 0.5, 9.2, 0.5 }, C.wood, "Wood", {}),
		p("Cloth", "Wedge", { 0, 9.6, 0.4 }, { 11, 1.8, 6 }, C.rust, "Fabric", { style = "sail" }),
		p("PotA", "Ball", { -2.6, 4.4, 0 }, { 1.4, 1.7, 1.4 }, C.celadon, "Marble", { style = "pot" }),
		p("PotB", "Ball", { 0.4, 4.3, 0.3 }, { 1.2, 1.4, 1.2 }, C.gold, "Marble", { style = "pot" }),
	},
}
P.workbench = {
	ground = 0,
	parts = {
		p("Wheel", "Cylinder", { 0, 2.8, 0 }, { 4.6, 0.6, 4.6 }, C.stone, "Slate", {}),
		p("Stem", "Cylinder", { 0, 1.3, 0 }, { 1.2, 2.6, 1.2 }, C.wood, "Wood", {}),
		p("Clay", "Ball", { 0, 3.7, 0 }, { 2, 1.8, 2 }, C.clay, "SmoothPlastic", { style = "pot" }),
		p("Rack", "Block", { 5, 3, 0 }, { 1.4, 6, 6 }, C.wood, "WoodPlanks", {}),
	},
}
P.firepit = {
	ground = 0,
	parts = {
		p("Ring", "Cylinder", { 0, 0.5, 0 }, { 7, 1, 7 }, C.soot, "Slate", { style = "pot" }),
		p("Coals", "Cylinder", { 0, 0.9, 0 }, { 5, 0.6, 5 }, C.ember, "Neon", { light = 28 }),
	},
}
P.kilnarch = {
	ground = 0,
	parts = {
		p("PillarA", "Block", { -14, 15, 0 }, { 8, 30, 9 }, C.brick, "Brick", { style = "bricks" }),
		p("PillarB", "Block", { 14, 15, 0 }, { 8, 30, 9 }, C.brick, "Brick", { style = "bricks" }),
		p("Lintel", "Block", { 0, 33, 0 }, { 40, 8, 10 }, C.soot, "Basalt", { style = "bricks" }),
		p("Seam", "Block", { 0, 33, -5.2 }, { 34, 1, 0.4 }, C.gold, "Neon", { light = 20 }),
	},
}
P.letter = {
	ground = 0,
	parts = {
		p(
			"Leaf",
			"Block",
			{ 0, 1.3, 0 },
			{ 2.4, 0.16, 1.7 },
			C.cream,
			"Fabric",
			{ rot = { 24, 18, 0 }, style = "page" }
		),
		p("Fold", "Wedge", { 0, 1.55, 0.1 }, { 2.2, 0.3, 0.8 }, C.leafB, "Fabric", { rot = { 24, 18, 0 } }),
		p("Glow", "Ball", { 0, 0.6, 0 }, { 0.7, 0.7, 0.7 }, C.gold, "Neon", { light = 14 }),
	},
}
P.belltongue = {
	ground = 0,
	parts = {
		p("Rod", "Cylinder", { 0, 3, 0 }, { 0.8, 6, 0.8 }, C.soot, "Metal", { rot = { 0, 0, 24 } }),
		p("Weight", "Ball", { 1.2, 0.9, 0 }, { 2.4, 2.4, 2.4 }, C.gold, "Foil", { style = "pot" }),
		p("Glow", "Ball", { 1.2, 0.9, 0 }, { 2.5, 0.5, 2.5 }, C.gold, "Neon", { light = 22 }),
	},
}
P.makermark = {
	ground = 0,
	parts = {
		p("Tile", "Block", { 0, 1.1, 0 }, { 2.2, 2.2, 0.4 }, C.clay, "Marble", { rot = { -14, 0, 0 } }),
		p(
			"Stamp",
			"Cylinder",
			{ 0, 1.1, -0.26 },
			{ 1.2, 0.2, 1.2 },
			C.gold,
			"Neon",
			{ rot = { 76, 0, 0 }, light = 9 }
		),
	},
}
P.pickup = {
	ground = 0,
	parts = {
		p("Pot", "Ball", { 0, 1.1, 0 }, { 1.9, 2.2, 1.9 }, C.celadon, "Marble", { style = "pot" }),
		p("Seam", "Ball", { 0, 1.2, 0 }, { 2, 0.4, 2 }, C.gold, "Neon", { light = 7 }),
	},
}

return Models
