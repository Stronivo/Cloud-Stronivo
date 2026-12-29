--!strict
-- Shared shape specs for creatures and props. The game builds them from parts;
-- blender/build.py builds finer meshes from the same numbers, and any mesh found
-- at ReplicatedStorage.Assets.<model>.<part> replaces its part automatically.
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
