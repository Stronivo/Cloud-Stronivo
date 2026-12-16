--!strict
-- Hub landmarks in the style of the map concept art: themed world gates (Golden
-- Desert, Volcano Papas, Space Fries, Frozen Fries, Papas City), the Shop, the
-- Rebirth temple and the Leaderboards, plus voxel trees, lamps and fences.
--
-- Every builder takes a CFrame whose -Z faces the plaza (the front).

local Kit = require(script.Parent.Kit)

local P = Kit.Palette

local Landmarks = {}

-- Landmarks are built at a compact size and scaled up so they read well from
-- across the big hub island.
local SCALE = 1.4

local function grow(m: Model, cf: CFrame)
	m.WorldPivot = cf
	m:ScaleTo(SCALE)
end

local function box(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	return Kit.part({
		name = name,
		size = size,
		cframe = cframe,
		color = color,
		material = material or Enum.Material.SmoothPlastic,
		parent = parent,
	})
end

local function neon(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3
): Part
	return Kit.part({
		name = name,
		size = size,
		cframe = cframe,
		color = color,
		material = Enum.Material.Neon,
		castShadow = false,
		parent = parent,
	})
end

local function ball(
	parent: Instance,
	name: string,
	d: number,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	return Kit.part({
		name = name,
		size = Vector3.new(d, d, d),
		cframe = cframe,
		color = color,
		material = material or Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Ball,
		parent = parent,
	})
end

-- Sign board with big outlined text, like the concept art labels.
local function signBoard(
	parent: Instance,
	text: string,
	cframe: CFrame,
	size: Vector2,
	color: Color3
): TextLabel
	local board = box(parent, "Sign", Vector3.new(size.X, size.Y, 0.8), cframe, P.Ink)
	box(
		parent,
		"SignFrame",
		Vector3.new(size.X + 0.8, size.Y + 0.8, 0.6),
		cframe * CFrame.new(0, 0, 0.2),
		color,
		Enum.Material.Metal
	)
	local label = Kit.text(board, { text = text, color = color, stroke = true })
	label.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
	return label
end

-- Arched gateway with a glowing portal field. Returns the field (PortalTo is set
-- by the caller for world gates).
local function archway(
	parent: Instance,
	cf: CFrame,
	width: number,
	height: number,
	frameColor: Color3,
	glow: Color3,
	material: Enum.Material
): Part
	for side = -1, 1, 2 do
		box(
			parent,
			"ArchPost",
			Vector3.new(3, height, 3),
			cf * CFrame.new(side * (width / 2 + 1.5), height / 2, 0),
			frameColor,
			material
		)
	end
	box(
		parent,
		"ArchTop",
		Vector3.new(width + 6, 3, 3.2),
		cf * CFrame.new(0, height + 1.5, 0),
		frameColor,
		material
	)
	-- inner glowing rim
	for side = -1, 1, 2 do
		neon(
			parent,
			"Rim",
			Vector3.new(0.4, height, 0.5),
			cf * CFrame.new(side * (width / 2 + 0.1), height / 2, -1.4),
			glow
		)
	end
	neon(parent, "Rim", Vector3.new(width, 0.4, 0.5), cf * CFrame.new(0, height - 0.1, -1.4), glow)
	local field = Kit.part({
		name = "PortalField",
		size = Vector3.new(width, height, 0.6),
		cframe = cf * CFrame.new(0, height / 2, 0),
		color = glow,
		material = Enum.Material.Neon,
		transparency = 0.45,
		collide = false,
		query = false,
		touch = true,
		castShadow = false,
		parent = parent,
	})
	local swirl = Instance.new("ParticleEmitter")
	swirl.Color = ColorSequence.new(glow, Color3.new(1, 1, 1))
	swirl.LightEmission = 1
	swirl.Size = NumberSequence.new(0.8, 0)
	swirl.Speed = NumberRange.new(0.5, 2)
	swirl.Lifetime = NumberRange.new(1, 2)
	swirl.Rate = 18
	swirl.SpreadAngle = Vector2.new(30, 30)
	swirl.Parent = field
	local light = Instance.new("PointLight")
	light.Color = glow
	light.Range = 22
	light.Brightness = 1.5
	light.Parent = field
	return field
end

---------------------------------------------------------------------------
-- Scenery

function Landmarks.voxelTree(parent: Instance, position: Vector3, size: number)
	local tree = Kit.model("Tree", parent)
	local trunkH = 4 * size
	box(
		tree,
		"Trunk",
		Vector3.new(1.6, trunkH, 1.6) * size,
		CFrame.new(position + Vector3.new(0, trunkH / 2, 0)),
		Color3.fromRGB(120, 80, 50),
		Enum.Material.WoodPlanks
	)
	local leaf = Color3.fromRGB(80, 175, 60)
	local leafDark = Color3.fromRGB(60, 145, 50)
	local top = position + Vector3.new(0, trunkH, 0)
	box(
		tree,
		"Leaves",
		Vector3.new(7, 4, 7) * size,
		CFrame.new(top + Vector3.new(0, 1.5 * size, 0)),
		leafDark,
		Enum.Material.Grass
	)
	box(
		tree,
		"Leaves",
		Vector3.new(5, 3, 5) * size,
		CFrame.new(top + Vector3.new(0, 4.8 * size, 0)),
		leaf,
		Enum.Material.Grass
	)
	box(
		tree,
		"Leaves",
		Vector3.new(3, 2, 3) * size,
		CFrame.new(top + Vector3.new(0, 7 * size, 0)),
		leaf,
		Enum.Material.Grass
	)
end

function Landmarks.palm(parent: Instance, position: Vector3)
	local palm = Kit.model("Palm", parent)
	for i = 0, 5 do
		box(
			palm,
			"Trunk",
			Vector3.new(1.4, 2.2, 1.4),
			CFrame.new(position + Vector3.new(i * 0.25, 1.1 + i * 2.1, 0))
				* CFrame.Angles(0, i * 0.4, 0.08),
			Color3.fromRGB(150, 110, 70),
			Enum.Material.WoodPlanks
		)
	end
	local top = position + Vector3.new(1.4, 13, 0)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		Kit.part({
			name = "Frond",
			size = Vector3.new(1.6, 0.4, 7),
			cframe = CFrame.new(top)
				* CFrame.Angles(0, a, 0)
				* CFrame.new(0, -0.6, -3.2)
				* CFrame.Angles(math.rad(-25), 0, 0),
			color = Color3.fromRGB(70, 170, 70),
			material = Enum.Material.Grass,
			parent = palm,
		})
	end
end

-- Round flower bed with a hedge ring and a few colourful blooms.
function Landmarks.flowerBed(parent: Instance, position: Vector3, seed: number)
	local bed = Kit.model("FlowerBed", parent)
	local random = Random.new(seed)
	Kit.cylinder(
		"Soil",
		CFrame.new(position + Vector3.new(0, 0.35, 0)),
		9,
		0.7,
		Color3.fromRGB(110, 75, 50),
		Enum.Material.Ground,
		bed
	)
	Kit.cylinder(
		"Rim",
		CFrame.new(position + Vector3.new(0, 0.3, 0)),
		10,
		0.6,
		Color3.fromRGB(215, 205, 185),
		Enum.Material.Pavement,
		bed
	)
	local colors = {
		Color3.fromRGB(255, 90, 120),
		Color3.fromRGB(255, 210, 60),
		Color3.fromRGB(160, 110, 255),
		Color3.fromRGB(255, 150, 60),
		Color3.fromRGB(255, 255, 255),
	}
	for i = 1, 14 do
		local a = random:NextNumber(0, math.pi * 2)
		local r = random:NextNumber(0.5, 3.6)
		local p = position + Vector3.new(math.cos(a) * r, 0.9, math.sin(a) * r)
		box(bed, "Stem", Vector3.new(0.15, 0.8, 0.15), CFrame.new(p), Color3.fromRGB(70, 150, 60))
		ball(bed, "Bloom", 0.7, CFrame.new(p + Vector3.new(0, 0.55, 0)), colors[(i % #colors) + 1])
	end
	ball(
		bed,
		"Bush",
		2.6,
		CFrame.new(position + Vector3.new(0, 1.6, 0)),
		Color3.fromRGB(70, 160, 60),
		Enum.Material.Grass
	)
end

-- One themed prop for a world island (deterministic from seed).
function Landmarks.worldProp(parent: Instance, position: Vector3, theme: string, seed: number)
	local random = Random.new(seed)
	local kind = seed % 3
	if theme == "Desert" then
		if kind == 0 then
			Landmarks.palm(parent, position)
		else
			local rock = Color3.fromRGB(205, 160, 100)
			box(
				parent,
				"DesertRock",
				Vector3.new(6, 4, 5) * random:NextNumber(0.8, 1.6),
				CFrame.new(position + Vector3.new(0, 1.5, 0))
					* CFrame.Angles(0.1, random:NextNumber(0, 6), 0.15),
				rock,
				Enum.Material.Sandstone
			)
			Kit.part({
				name = "Cactus",
				size = Vector3.new(1.4, 5, 1.4),
				cframe = CFrame.new(position + Vector3.new(4, 2.5, 2)),
				color = Color3.fromRGB(70, 150, 70),
				material = Enum.Material.Grass,
				parent = parent,
			})
		end
	elseif theme == "Frozen" then
		if kind == 0 then
			local m = Kit.model("SnowTree", parent)
			box(
				m,
				"Trunk",
				Vector3.new(1.4, 4, 1.4),
				CFrame.new(position + Vector3.new(0, 2, 0)),
				Color3.fromRGB(110, 80, 60),
				Enum.Material.WoodPlanks
			)
			for i = 0, 2 do
				local w = 7 - i * 2
				box(
					m,
					"Pine",
					Vector3.new(w, 2.4, w),
					CFrame.new(position + Vector3.new(0, 4.5 + i * 2.4, 0)),
					Color3.fromRGB(60, 120, 90),
					Enum.Material.Grass
				)
				box(
					m,
					"Snow",
					Vector3.new(w - 0.6, 0.5, w - 0.6),
					CFrame.new(position + Vector3.new(0, 5.9 + i * 2.4, 0)),
					Color3.fromRGB(245, 250, 255),
					Enum.Material.Snow
				)
			end
		else
			for i = 0, 2 do
				local spike = Kit.part({
					name = "IceSpike",
					size = Vector3.new(1.6, 5 + i * 2, 1.6),
					cframe = CFrame.new(position + Vector3.new(i * 2 - 2, (5 + i * 2) / 2, i))
						* CFrame.Angles(0, 0, (i - 1) * 0.2),
					color = Color3.fromRGB(180, 225, 255),
					material = Enum.Material.Glass,
					transparency = 0.15,
					parent = parent,
				})
				spike.Reflectance = 0.2
			end
		end
	elseif theme == "Volcano" then
		local rock = Color3.fromRGB(55, 40, 40)
		box(
			parent,
			"LavaRock",
			Vector3.new(7, 5, 6) * random:NextNumber(0.8, 1.5),
			CFrame.new(position + Vector3.new(0, 2, 0))
				* CFrame.Angles(0.2, random:NextNumber(0, 6), 0.1),
			rock,
			Enum.Material.Basalt
		)
		neon(
			parent,
			"LavaCrack",
			Vector3.new(0.6, 0.3, 7),
			CFrame.new(position + Vector3.new(3, 0.2, 3))
				* CFrame.Angles(0, random:NextNumber(0, 6), 0),
			Color3.fromRGB(255, 110, 30)
		)
	else
		local color = if kind == 0
			then Color3.fromRGB(170, 90, 255)
			else Color3.fromRGB(90, 220, 255)
		for i = 0, 2 do
			local crystal = neon(
				parent,
				"Crystal",
				Vector3.new(1.6, 4 + i * 1.5, 1.6),
				CFrame.new(position + Vector3.new(i * 1.6 - 1.6, 2 + i * 0.7, 0))
					* CFrame.Angles(0, math.rad(45), (i - 1) * 0.25),
				color
			)
			crystal.Transparency = 0.15
		end
		box(
			parent,
			"MoonRock",
			Vector3.new(4, 2, 4),
			CFrame.new(position + Vector3.new(0, 0.8, 3)),
			Color3.fromRGB(80, 75, 110),
			Enum.Material.Slate
		)
	end
end

-- Street lamp. `lit` (default true) adds a glowing head and a PointLight; unlit lamps
-- get a warm frosted head instead (light budget, docs/VISUAL_DEVELOPMENT_PACKAGE.md §9.3).
function Landmarks.lamp(parent: Instance, position: Vector3, lit: boolean?)
	local isLit = lit ~= false
	local lamp = Kit.model("Lamp", parent)
	box(
		lamp,
		"LampBase",
		Vector3.new(1.2, 0.6, 1.2),
		CFrame.new(position + Vector3.new(0, 0.3, 0)),
		P.Frame,
		Enum.Material.Metal
	)
	box(
		lamp,
		"LampPost",
		Vector3.new(0.5, 7, 0.5),
		CFrame.new(position + Vector3.new(0, 3.8, 0)),
		P.Frame,
		Enum.Material.Metal
	)
	local head = if isLit
		then neon(
			lamp,
			"LampHead",
			Vector3.new(1.3, 1.3, 1.3),
			CFrame.new(position + Vector3.new(0, 7.8, 0)),
			P.Lamp
		)
		else box(
			lamp,
			"LampHead",
			Vector3.new(1.3, 1.3, 1.3),
			CFrame.new(position + Vector3.new(0, 7.8, 0)),
			Color3.fromRGB(255, 236, 200),
			Enum.Material.Glass
		)
	box(
		lamp,
		"LampCap",
		Vector3.new(1.8, 0.4, 1.8),
		CFrame.new(position + Vector3.new(0, 8.6, 0)),
		P.Frame,
		Enum.Material.Metal
	)
	if isLit then
		local light = Instance.new("PointLight")
		light.Color = P.Lamp
		light.Range = 16
		light.Brightness = 1.2
		light.Shadows = false
		light.Parent = head
	end
end

function Landmarks.fence(parent: Instance, a: Vector3, b: Vector3)
	local fence = Kit.model("Fence", parent)
	local length = (b - a).Magnitude
	local posts = math.max(math.floor(length / 5), 1)
	local wood = Color3.fromRGB(160, 110, 65)
	for i = 0, posts do
		local p = a:Lerp(b, i / posts)
		box(
			fence,
			"FencePost",
			Vector3.new(0.6, 2.6, 0.6),
			CFrame.new(p + Vector3.new(0, 1.3, 0)),
			wood,
			Enum.Material.WoodPlanks
		)
	end
	local look = CFrame.lookAt((a + b) / 2, b)
	for _, y in { 1, 2 } do
		box(
			fence,
			"FenceRail",
			Vector3.new(0.3, 0.35, length),
			look + Vector3.new(0, y, 0),
			wood,
			Enum.Material.WoodPlanks
		)
	end
end

---------------------------------------------------------------------------
-- World gates

export type GateTheme = "Desert" | "Volcano" | "Space" | "Frozen"

local THEMES = {
	Desert = {
		frame = Color3.fromRGB(225, 185, 110),
		material = Enum.Material.Sandstone,
		glow = Color3.fromRGB(255, 200, 60),
		sign = Color3.fromRGB(255, 205, 80),
	},
	Volcano = {
		frame = Color3.fromRGB(55, 40, 40),
		material = Enum.Material.Basalt,
		glow = Color3.fromRGB(255, 110, 30),
		sign = Color3.fromRGB(255, 140, 50),
	},
	Space = {
		frame = Color3.fromRGB(70, 50, 130),
		material = Enum.Material.Slate,
		glow = Color3.fromRGB(170, 90, 255),
		sign = Color3.fromRGB(210, 170, 255),
	},
	Frozen = {
		frame = Color3.fromRGB(190, 230, 255),
		material = Enum.Material.Ice,
		glow = Color3.fromRGB(110, 220, 255),
		sign = Color3.fromRGB(150, 230, 255),
	},
}

local function desertScenery(m: Model, cf: CFrame)
	local sand = Color3.fromRGB(230, 195, 125)
	-- stepped temple behind the gate
	for i = 0, 4 do
		local w = 34 - i * 6
		box(
			m,
			"TempleStep",
			Vector3.new(w, 4, w * 0.8),
			cf * CFrame.new(0, 2 + i * 4, 14),
			sand,
			Enum.Material.Sandstone
		)
	end
	box(
		m,
		"TempleTop",
		Vector3.new(8, 3, 6),
		cf * CFrame.new(0, 21.5, 14),
		Color3.fromRGB(255, 200, 60),
		Enum.Material.Foil
	)
	for side = -1, 1, 2 do
		Landmarks.palm(m, (cf * CFrame.new(side * 17, 0, -4)).Position)
		box(
			m,
			"Obelisk",
			Vector3.new(2.2, 12, 2.2),
			cf * CFrame.new(side * 12, 6, -2),
			sand,
			Enum.Material.Sandstone
		)
		box(
			m,
			"ObeliskTip",
			Vector3.new(1.4, 1.4, 1.4),
			cf * CFrame.new(side * 12, 12.6, -2) * CFrame.Angles(0, math.rad(45), 0),
			Color3.fromRGB(255, 200, 60),
			Enum.Material.Foil
		)
		Kit.part({
			name = "Cactus",
			size = Vector3.new(1.6, 5, 1.6),
			cframe = cf * CFrame.new(side * 22, 2.5, 6),
			color = Color3.fromRGB(70, 150, 70),
			material = Enum.Material.Grass,
			parent = m,
		})
	end
end

local function volcanoScenery(m: Model, cf: CFrame)
	local rock = Color3.fromRGB(60, 45, 45)
	local tiers = {
		{ 40, 8, 30, 0 },
		{ 32, 8, 24, 2 },
		{ 24, 8, 18, 4 },
		{ 16, 7, 12, 5 },
	}
	local y = 0
	for _, t in tiers do
		box(
			m,
			"Rock",
			Vector3.new(t[1], t[2], t[3]),
			cf * CFrame.new(0, y + t[2] / 2, 14 + t[4]) * CFrame.Angles(0, math.rad(t[4] * 3), 0),
			rock,
			Enum.Material.Basalt
		)
		y += t[2]
	end
	-- crater glow and lava flows
	neon(
		m,
		"Crater",
		Vector3.new(9, 1, 7),
		cf * CFrame.new(0, y + 0.2, 19),
		Color3.fromRGB(255, 90, 20)
	)
	for _, x in { -6, 5 } do
		neon(
			m,
			"LavaFlow",
			Vector3.new(2, 0.6, 18),
			cf * CFrame.new(x, y - 10, 6) * CFrame.Angles(math.rad(48), 0, 0),
			Color3.fromRGB(255, 110, 25)
		)
	end
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(90, 80, 80)
	smoke.Opacity = 0.15
	smoke.RiseVelocity = 6
	smoke.Size = 6
	local vent = box(m, "Vent", Vector3.new(1, 1, 1), cf * CFrame.new(0, y + 1, 19), rock)
	vent.Transparency = 1
	smoke.Parent = vent
	for side = -1, 1, 2 do
		box(
			m,
			"Boulder",
			Vector3.new(5, 4, 5),
			cf * CFrame.new(side * 21, 2, -2) * CFrame.Angles(0.2, side * 0.6, 0.1),
			rock,
			Enum.Material.Basalt
		)
		neon(
			m,
			"LavaPool",
			Vector3.new(6, 0.3, 4),
			cf * CFrame.new(side * 14, 0.2, -6),
			Color3.fromRGB(255, 100, 20)
		)
	end
end

local function spaceScenery(m: Model, cf: CFrame)
	local hull = Color3.fromRGB(55, 45, 100)
	box(m, "Keep", Vector3.new(30, 16, 16), cf * CFrame.new(0, 8, 12), hull, Enum.Material.Slate)
	for side = -1, 1, 2 do
		local tower = cf * CFrame.new(side * 17, 0, 8)
		Kit.cylinder("Tower", tower * CFrame.new(0, 13, 0), 9, 26, hull, Enum.Material.Slate, m)
		Kit.cylinder(
			"TowerTrim",
			tower * CFrame.new(0, 26.3, 0),
			10,
			0.8,
			Color3.fromRGB(90, 230, 255),
			Enum.Material.Neon,
			m
		)
		Kit.cylinder(
			"Spire",
			tower * CFrame.new(0, 29, 0),
			5,
			5,
			Color3.fromRGB(150, 90, 255),
			Enum.Material.Neon,
			m
		)
		for y = 6, 22, 6 do
			neon(
				m,
				"Window",
				Vector3.new(1.2, 2.4, 0.4),
				tower * CFrame.new(0, y, -4.6),
				Color3.fromRGB(90, 230, 255)
			)
		end
	end
	-- floating ringed planet above the keep
	local planet = ball(m, "Planet", 8, cf * CFrame.new(0, 30, 12), Color3.fromRGB(230, 120, 200))
	planet.Material = Enum.Material.SmoothPlastic
	local ring = Kit.part({
		name = "PlanetRing",
		size = Vector3.new(0.4, 14, 14),
		cframe = cf * CFrame.new(0, 30, 12) * CFrame.Angles(0.35, 0, math.pi / 2 + 0.25),
		color = Color3.fromRGB(255, 220, 150),
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		transparency = 0.35,
		collide = false,
		parent = m,
	})
	ring.CastShadow = false
	for i = 1, 10 do
		local star = neon(
			m,
			"Star",
			Vector3.new(0.5, 0.5, 0.5),
			cf * CFrame.new((i % 5 - 2) * 7, 22 + (i % 3) * 4, 4 + (i % 4) * 4),
			Color3.new(1, 1, 1)
		)
		star.Shape = Enum.PartType.Ball
	end
end

local function frozenScenery(m: Model, cf: CFrame)
	local ice = Color3.fromRGB(180, 225, 255)
	local snow = Color3.fromRGB(245, 250, 255)
	box(m, "IceWall", Vector3.new(32, 14, 14), cf * CFrame.new(0, 7, 12), ice, Enum.Material.Ice)
	box(
		m,
		"Snowcap",
		Vector3.new(33, 1.4, 15),
		cf * CFrame.new(0, 14.6, 12),
		snow,
		Enum.Material.Snow
	)
	for side = -1, 1, 2 do
		local tower = cf * CFrame.new(side * 16, 0, 9)
		box(
			m,
			"IceTower",
			Vector3.new(8, 24, 8),
			tower * CFrame.new(0, 12, 0),
			ice,
			Enum.Material.Ice
		)
		box(
			m,
			"TowerSnow",
			Vector3.new(9, 1.4, 9),
			tower * CFrame.new(0, 24.6, 0),
			snow,
			Enum.Material.Snow
		)
		Kit.wedge({
			name = "IceRoof",
			size = Vector3.new(8, 6, 4),
			cframe = tower * CFrame.new(0, 28.2, -2),
			color = Color3.fromRGB(120, 200, 255),
			material = Enum.Material.Ice,
			parent = m,
		})
		Kit.wedge({
			name = "IceRoof",
			size = Vector3.new(8, 6, 4),
			cframe = tower * CFrame.new(0, 28.2, 2) * CFrame.Angles(0, math.pi, 0),
			color = Color3.fromRGB(120, 200, 255),
			material = Enum.Material.Ice,
			parent = m,
		})
		for i = 0, 2 do
			local spike = Kit.part({
				name = "IceSpike",
				size = Vector3.new(1.6, 6 + i * 2, 1.6),
				cframe = cf
					* CFrame.new(side * (20 + i * 2.5), (6 + i * 2) / 2, -4 + i * 3)
					* CFrame.Angles(0, 0, side * 0.15),
				color = ice,
				material = Enum.Material.Glass,
				transparency = 0.2,
				parent = m,
			})
			spike.Reflectance = 0.2
		end
		box(
			m,
			"SnowPile",
			Vector3.new(6, 1.6, 5),
			cf * CFrame.new(side * 12, 0.8, -6),
			snow,
			Enum.Material.Snow
		)
	end
end

-- Builds a themed gate building. Returns the portal field (PortalTo = worldId).
function Landmarks.worldGate(
	parent: Instance,
	cf: CFrame,
	worldId: string,
	title: string,
	theme: GateTheme
): Part
	local m = Kit.model("Gate_" .. worldId, parent)
	local t = THEMES[theme]
	if theme == "Desert" then
		desertScenery(m, cf)
	elseif theme == "Volcano" then
		volcanoScenery(m, cf)
	elseif theme == "Space" then
		spaceScenery(m, cf)
	else
		frozenScenery(m, cf)
	end
	-- plaza-facing courtyard and gate
	box(
		m,
		"Courtyard",
		Vector3.new(30, 0.4, 14),
		cf * CFrame.new(0, 0.2, -2),
		t.frame:Lerp(Color3.new(1, 1, 1), 0.35),
		Enum.Material.Pavement
	)
	local field = archway(m, cf * CFrame.new(0, 0, 4), 12, 16, t.frame, t.glow, t.material)
	field:SetAttribute("PortalTo", worldId)
	signBoard(m, title, cf * CFrame.new(0, 21.5, 2.2), Vector2.new(22, 4.5), t.sign)
	grow(m, cf)
	return field
end

-- Gate back to the hub inside each world, in that world's theme.
function Landmarks.returnGate(parent: Instance, cf: CFrame, theme: GateTheme): Part
	local m = Kit.model("ReturnGate", parent)
	local t = THEMES[theme]
	box(
		m,
		"Courtyard",
		Vector3.new(24, 0.4, 12),
		cf * CFrame.new(0, 0.2, -1),
		t.frame:Lerp(Color3.new(1, 1, 1), 0.35),
		Enum.Material.Pavement
	)
	local field = archway(
		m,
		cf * CFrame.new(0, 0, 2),
		12,
		16,
		t.frame,
		Color3.fromRGB(255, 205, 70),
		t.material
	)
	field:SetAttribute("PortalTo", "City")
	signBoard(
		m,
		"BACK TO HUB",
		cf * CFrame.new(0, 21.5, 0.2),
		Vector2.new(18, 4),
		Color3.fromRGB(255, 215, 90)
	)
	return field
end

---------------------------------------------------------------------------
-- Papas City district (opens the Collection)

function Landmarks.city(parent: Instance, cf: CFrame): Part
	local m = Kit.model("PapasCity", parent)
	type Building = { x: number, h: number, w: number, color: Color3 }
	local buildings: { Building } = {
		{ x = -16, h = 26, w = 12, color = Color3.fromRGB(240, 90, 150) },
		{ x = 16, h = 22, w = 12, color = Color3.fromRGB(70, 140, 240) },
		{ x = -27, h = 16, w = 9, color = Color3.fromRGB(255, 190, 60) },
		{ x = 27, h = 18, w = 9, color = Color3.fromRGB(120, 210, 120) },
	}
	for _, b in buildings do
		local base = cf * CFrame.new(b.x, 0, 12)
		box(
			m,
			"Building",
			Vector3.new(b.w, b.h, 10),
			base * CFrame.new(0, b.h / 2, 0),
			b.color,
			Enum.Material.Concrete
		)
		box(
			m,
			"Roof",
			Vector3.new(b.w + 1, 1, 11),
			base * CFrame.new(0, b.h + 0.5, 0),
			P.Frame,
			Enum.Material.Metal
		)
		for row = 1, math.floor(b.h / 5) - 1 do
			for col = -1, 1 do
				neon(
					m,
					"Window",
					Vector3.new(b.w / 4.5, 2, 0.3),
					base * CFrame.new(col * b.w / 3.4, row * 5, -5.1),
					P.Lamp
				)
			end
		end
	end
	local field = archway(
		m,
		cf * CFrame.new(0, 0, 4),
		12,
		16,
		Color3.fromRGB(240, 80, 160),
		Color3.fromRGB(255, 120, 210),
		Enum.Material.Metal
	)
	field.Name = "CollectionDoor"
	field.CanTouch = false
	field:SetAttribute("OpenUI", "Index")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = "Collection"
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = field
	signBoard(
		m,
		"PAPAS CITY",
		cf * CFrame.new(0, 21.5, 2.2),
		Vector2.new(22, 4.5),
		Color3.fromRGB(255, 140, 210)
	)
	box(
		m,
		"Courtyard",
		Vector3.new(30, 0.4, 14),
		cf * CFrame.new(0, 0.2, -2),
		Color3.fromRGB(210, 205, 215),
		Enum.Material.Pavement
	)
	grow(m, cf)
	return field
end

---------------------------------------------------------------------------
-- Shop

function Landmarks.shop(parent: Instance, cf: CFrame): Part
	local m = Kit.model("Shop", parent)
	local cream = Color3.fromRGB(255, 245, 225)
	box(
		m,
		"ShopBody",
		Vector3.new(30, 14, 18),
		cf * CFrame.new(0, 7, 6),
		cream,
		Enum.Material.Plaster
	)
	box(
		m,
		"ShopBase",
		Vector3.new(31, 2, 19),
		cf * CFrame.new(0, 1, 6),
		Color3.fromRGB(200, 60, 55),
		Enum.Material.Brick
	)
	box(
		m,
		"ShopRoof",
		Vector3.new(32, 2, 20),
		cf * CFrame.new(0, 15, 6),
		Color3.fromRGB(210, 50, 45),
		Enum.Material.SmoothPlastic
	)
	-- striped awning
	for i = 0, 9 do
		local x = -13.5 + i * 3
		Kit.part({
			name = "Awning",
			size = Vector3.new(3, 0.4, 6),
			cframe = cf * CFrame.new(x, 11.5, -5.5) * CFrame.Angles(math.rad(-20), 0, 0),
			color = if i % 2 == 0 then Color3.fromRGB(220, 50, 45) else Color3.new(1, 1, 1),
			material = Enum.Material.Fabric,
			parent = m,
		})
	end
	-- windows and door
	for side = -1, 1, 2 do
		Kit.glass("ShopWindow", Vector3.new(8, 6, 0.4), cf * CFrame.new(side * 9, 6, -3.1), m)
	end
	local counter = box(
		m,
		"Counter",
		Vector3.new(10, 4, 3),
		cf * CFrame.new(0, 2, -5),
		Color3.fromRGB(150, 100, 60),
		Enum.Material.WoodPlanks
	)
	counter:SetAttribute("OpenUI", "Shop")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = "Shop"
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter
	signBoard(
		m,
		"SHOP",
		cf * CFrame.new(0, 18.5, -3),
		Vector2.new(14, 5),
		Color3.fromRGB(255, 220, 80)
	)
	-- shopping cart icon on the sign posts
	for side = -1, 1, 2 do
		box(
			m,
			"SignPost",
			Vector3.new(0.6, 3, 0.6),
			cf * CFrame.new(side * 5, 15.6, -3),
			P.Frame,
			Enum.Material.Metal
		)
	end
	grow(m, cf)
	return counter
end

---------------------------------------------------------------------------
-- Rebirth temple

function Landmarks.rebirth(parent: Instance, cf: CFrame): Part
	local m = Kit.model("RebirthTemple", parent)
	local purple = Color3.fromRGB(140, 70, 220)
	local marble = Color3.fromRGB(245, 240, 255)
	for i = 0, 2 do
		box(
			m,
			"Step",
			Vector3.new(30 - i * 3, 1.2, 22 - i * 3),
			cf * CFrame.new(0, 0.6 + i * 1.2, 4),
			marble,
			Enum.Material.Marble
		)
	end
	for _, x in { -11, -4, 4, 11 } do
		Kit.cylinder(
			"Column",
			cf * CFrame.new(x, 3.6 + 6.5, -3),
			2.4,
			13,
			marble,
			Enum.Material.Marble,
			m
		)
		Kit.cylinder(
			"ColumnBand",
			cf * CFrame.new(x, 16.3, -3),
			2.8,
			0.6,
			purple,
			Enum.Material.Neon,
			m
		)
	end
	box(
		m,
		"Wall",
		Vector3.new(26, 14, 2),
		cf * CFrame.new(0, 10.6, 11),
		purple,
		Enum.Material.Slate
	)
	box(m, "Roof", Vector3.new(30, 2.4, 20), cf * CFrame.new(0, 18, 4), purple, Enum.Material.Slate)
	Kit.wedge({
		name = "Pediment",
		size = Vector3.new(30, 5, 10),
		cframe = cf * CFrame.new(0, 21.7, -1),
		color = purple,
		material = Enum.Material.Slate,
		parent = m,
	})
	Kit.wedge({
		name = "Pediment",
		size = Vector3.new(30, 5, 10),
		cframe = cf * CFrame.new(0, 21.7, 9) * CFrame.Angles(0, math.pi, 0),
		color = purple,
		material = Enum.Material.Slate,
		parent = m,
	})
	local altar = box(
		m,
		"Altar",
		Vector3.new(5, 3, 5),
		cf * CFrame.new(0, 5.1, 3),
		marble,
		Enum.Material.Marble
	)
	local crystal = neon(
		m,
		"Crystal",
		Vector3.new(3, 5, 3),
		cf * CFrame.new(0, 10, 3) * CFrame.Angles(0, math.rad(45), math.rad(15)),
		Color3.fromRGB(200, 120, 255)
	)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(200, 120, 255)
	light.Range = 24
	light.Brightness = 2
	light.Parent = crystal
	altar:SetAttribute("OpenUI", "Rebirth")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Rebirth"
	prompt.ObjectText = "Temple"
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = altar
	signBoard(
		m,
		"REBIRTH",
		cf * CFrame.new(0, 21, -6.4),
		Vector2.new(16, 4),
		Color3.fromRGB(220, 180, 255)
	)
	grow(m, cf)
	return altar
end

---------------------------------------------------------------------------
-- Leaderboards

function Landmarks.leaderboards(parent: Instance, cf: CFrame): { [string]: Frame }
	local m = Kit.model("Leaderboards", parent)
	local gold = Color3.fromRGB(255, 195, 50)
	box(
		m,
		"Plinth",
		Vector3.new(44, 1.2, 12),
		cf * CFrame.new(0, 0.6, 4),
		Color3.fromRGB(230, 220, 200),
		Enum.Material.Marble
	)
	local frames: { [string]: Frame } = {}
	local kinds =
		{ { "Speed", "TOP SPEED" }, { "Coins", "TOP CASH" }, { "Rebirths", "TOP REBIRTHS" } }
	for i, kind in kinds do
		local x = (i - 2) * 14.5
		local bcf = cf * CFrame.new(x, 9.5, 4)
		box(
			m,
			"BoardFrame",
			Vector3.new(13.6, 16.6, 1),
			bcf * CFrame.new(0, 0, 0.3),
			gold,
			Enum.Material.Metal
		)
		local board = box(m, "Board_" .. kind[1], Vector3.new(12.4, 15.4, 0.6), bcf, P.Ink)
		box(
			m,
			"BoardLeg",
			Vector3.new(1.2, 1.4, 1.2),
			bcf * CFrame.new(0, -8.6, 0),
			gold,
			Enum.Material.Metal
		)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		gui.Parent = board
		local frame = Instance.new("Frame")
		frame.Name = "Content"
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = Color3.fromRGB(30, 28, 48)
		frame.Parent = gui
		local titleLabel = Instance.new("TextLabel")
		titleLabel.Name = "Title"
		titleLabel.Size = UDim2.fromScale(1, 0.12)
		titleLabel.BackgroundColor3 = gold
		titleLabel.FontFace =
			Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
		titleLabel.TextScaled = true
		titleLabel.TextColor3 = P.Ink
		titleLabel.Text = kind[2]
		titleLabel.Parent = frame
		frames[kind[1]] = frame
	end
	-- trophy on top
	local tcf = cf * CFrame.new(0, 19.5, 4)
	Kit.cylinder("TrophyBase", tcf, 4, 1.2, gold, Enum.Material.Metal, m)
	Kit.cylinder("TrophyStem", tcf * CFrame.new(0, 1.6, 0), 1, 2, gold, Enum.Material.Metal, m)
	local cup = ball(m, "TrophyCup", 4.5, tcf * CFrame.new(0, 4, 0), gold, Enum.Material.Foil)
	cup.Size = Vector3.new(4.5, 4, 4.5)
	for side = -1, 1, 2 do
		Kit.cylinder(
			"TrophyHandle",
			tcf * CFrame.new(side * 2.6, 4.2, 0) * CFrame.Angles(math.pi / 2, 0, 0),
			1.8,
			0.4,
			gold,
			Enum.Material.Metal,
			m
		)
	end
	signBoard(
		m,
		"LEADERBOARDS",
		cf * CFrame.new(0, 2.6, -2.5) * CFrame.Angles(math.rad(-15), 0, 0),
		Vector2.new(20, 3),
		gold
	)
	grow(m, cf)
	return frames
end

return Landmarks
