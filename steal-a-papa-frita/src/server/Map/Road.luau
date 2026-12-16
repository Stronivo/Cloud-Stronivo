--!strict
-- The long road: ground, road surface, side cliffs, a themed arch at the start of
-- every zone and the scenery of each zone (farm, desert, candy, ice, mushrooms,
-- jungle, volcano). Layout (s = distance along the road) lives in Shared/Layout.
--
-- Scenery keeps out of the "meadow" next to the road (|x| < MEADOW), where the
-- wild Papa families graze, so chases are never blocked by props.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Layout"))
local Kit = require(script.Parent.Kit)
local Landmarks = require(script.Parent.Landmarks)

local Road = {}

local HALF_ROAD = Layout.ROAD_WIDTH / 2
local HALF = Layout.HALF_WIDTH
local MEADOW = 62
local GROUND_TOP = -0.3 -- grass sits a hair below road and base floors (no z-fighting)
local ROAD_TOP = 0.1

export type Style = {
	ground: Color3,
	groundMat: Enum.Material,
	road: Color3,
	roadMat: Enum.Material,
	edge: Color3,
	rock: Color3,
	rockMat: Enum.Material,
	cliffTop: Color3?, -- grass/snow cap on the cliffs (nil = bare rock)
	arch: Color3,
	archMat: Enum.Material,
	glow: Color3,
}

Road.STYLE = table.freeze({
	Home = {
		ground = Color3.fromRGB(100, 190, 75),
		groundMat = Enum.Material.Grass,
		road = Color3.fromRGB(222, 212, 192),
		roadMat = Enum.Material.Cobblestone,
		edge = Color3.fromRGB(160, 110, 65),
		rock = Color3.fromRGB(130, 125, 135),
		rockMat = Enum.Material.Slate,
		cliffTop = Color3.fromRGB(90, 175, 65),
		arch = Color3.fromRGB(140, 95, 55),
		archMat = Enum.Material.WoodPlanks,
		glow = Color3.fromRGB(255, 200, 60),
	},
	Farm = {
		ground = Color3.fromRGB(110, 195, 80),
		groundMat = Enum.Material.Grass,
		road = Color3.fromRGB(190, 150, 100),
		roadMat = Enum.Material.Ground,
		edge = Color3.fromRGB(160, 110, 65),
		rock = Color3.fromRGB(135, 125, 130),
		rockMat = Enum.Material.Slate,
		cliffTop = Color3.fromRGB(90, 175, 65),
		arch = Color3.fromRGB(190, 60, 50),
		archMat = Enum.Material.WoodPlanks,
		glow = Color3.fromRGB(255, 230, 120),
	},
	Desert = {
		ground = Color3.fromRGB(240, 205, 130),
		groundMat = Enum.Material.Sand,
		road = Color3.fromRGB(215, 175, 110),
		roadMat = Enum.Material.Sandstone,
		edge = Color3.fromRGB(190, 140, 80),
		rock = Color3.fromRGB(205, 150, 90),
		rockMat = Enum.Material.Sandstone,
		cliffTop = nil,
		arch = Color3.fromRGB(225, 185, 110),
		archMat = Enum.Material.Sandstone,
		glow = Color3.fromRGB(255, 200, 60),
	},
	Candy = {
		ground = Color3.fromRGB(255, 190, 225),
		groundMat = Enum.Material.SmoothPlastic,
		road = Color3.fromRGB(255, 240, 250),
		roadMat = Enum.Material.SmoothPlastic,
		edge = Color3.fromRGB(255, 110, 180),
		rock = Color3.fromRGB(225, 150, 210),
		rockMat = Enum.Material.SmoothPlastic,
		cliffTop = Color3.fromRGB(255, 250, 255),
		arch = Color3.fromRGB(255, 120, 190),
		archMat = Enum.Material.SmoothPlastic,
		glow = Color3.fromRGB(255, 160, 220),
	},
	Frozen = {
		ground = Color3.fromRGB(235, 245, 255),
		groundMat = Enum.Material.Snow,
		road = Color3.fromRGB(190, 225, 250),
		roadMat = Enum.Material.Ice,
		edge = Color3.fromRGB(140, 200, 245),
		rock = Color3.fromRGB(150, 190, 230),
		rockMat = Enum.Material.Glacier,
		cliffTop = Color3.fromRGB(245, 250, 255),
		arch = Color3.fromRGB(190, 230, 255),
		archMat = Enum.Material.Ice,
		glow = Color3.fromRGB(110, 220, 255),
	},
	Mushroom = {
		ground = Color3.fromRGB(80, 60, 110),
		groundMat = Enum.Material.Grass,
		road = Color3.fromRGB(120, 100, 150),
		roadMat = Enum.Material.Cobblestone,
		edge = Color3.fromRGB(190, 90, 255),
		rock = Color3.fromRGB(70, 55, 95),
		rockMat = Enum.Material.Slate,
		cliffTop = Color3.fromRGB(70, 50, 100),
		arch = Color3.fromRGB(90, 60, 140),
		archMat = Enum.Material.Slate,
		glow = Color3.fromRGB(200, 110, 255),
	},
	Jungle = {
		ground = Color3.fromRGB(60, 150, 60),
		groundMat = Enum.Material.Grass,
		road = Color3.fromRGB(150, 140, 110),
		roadMat = Enum.Material.Cobblestone,
		edge = Color3.fromRGB(90, 70, 45),
		rock = Color3.fromRGB(95, 110, 90),
		rockMat = Enum.Material.Slate,
		cliffTop = Color3.fromRGB(50, 140, 55),
		arch = Color3.fromRGB(60, 170, 80),
		archMat = Enum.Material.Grass,
		glow = Color3.fromRGB(150, 255, 120),
	},
	City = {
		ground = Color3.fromRGB(120, 175, 90),
		groundMat = Enum.Material.Grass,
		road = Color3.fromRGB(70, 72, 80),
		roadMat = Enum.Material.Asphalt,
		edge = Color3.fromRGB(235, 235, 225),
		rock = Color3.fromRGB(120, 120, 135),
		rockMat = Enum.Material.Slate,
		cliffTop = Color3.fromRGB(100, 170, 80),
		arch = Color3.fromRGB(60, 65, 80),
		archMat = Enum.Material.Metal,
		glow = Color3.fromRGB(255, 200, 60),
	},
	Volcano = {
		ground = Color3.fromRGB(70, 45, 40),
		groundMat = Enum.Material.Basalt,
		road = Color3.fromRGB(95, 75, 70),
		roadMat = Enum.Material.Basalt,
		edge = Color3.fromRGB(255, 100, 30),
		rock = Color3.fromRGB(55, 38, 35),
		rockMat = Enum.Material.Basalt,
		cliffTop = nil,
		arch = Color3.fromRGB(50, 35, 35),
		archMat = Enum.Material.Basalt,
		glow = Color3.fromRGB(255, 110, 30),
	},
} :: { [string]: Style })

---------------------------------------------------------------------------
-- Small builders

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
		shape = Enum.PartType.Ball,
		parent = parent,
	})
end

-- Flat slab between s0..s1 and x0..x1 with its top at `top`.
local function slab(
	parent: Instance,
	name: string,
	s0: number,
	s1: number,
	x0: number,
	x1: number,
	top: number,
	thickness: number,
	color: Color3,
	material: Enum.Material
): Part
	return box(
		parent,
		name,
		Vector3.new(x1 - x0, thickness, s1 - s0),
		CFrame.new((x0 + x1) / 2, top - thickness / 2, -(s0 + s1) / 2),
		color,
		material
	)
end

-- Areas kept free of random props (buildings, secrets), flat circles.
local reserved: { { position: Vector3, radius: number } } = {}

function Road.reserve(position: Vector3, radius: number)
	table.insert(reserved, { position = Vector3.new(position.X, 0, position.Z), radius = radius })
end

function Road.isFree(position: Vector3): boolean
	for _, area in reserved do
		if (Vector3.new(position.X, 0, position.Z) - area.position).Magnitude < area.radius then
			return false
		end
	end
	return true
end

-- Random free point on one side of the road, outside the meadow.
function Road.sidePoint(random: Random, s0: number, s1: number): Vector3
	local point = Vector3.zero
	for _ = 1, 12 do
		local side = if random:NextNumber() < 0.5 then -1 else 1
		local x = side * random:NextNumber(MEADOW + 4, HALF - 14)
		point = Layout.point(random:NextNumber(s0 + 12, s1 - 12), x)
		if Road.isFree(point) then
			break
		end
	end
	return point
end

-- Lamps on both road edges. Only every `litEvery`-th pair glows and casts light
-- (nil = all lit); the rest are unlit lamps (light budget).
function Road.lampRow(parent: Instance, s0: number, s1: number, step: number, litEvery: number?)
	local s = s0 + step / 2
	local index = 0
	while s < s1 do
		local lit = litEvery == nil or index % litEvery == 0
		for side = -1, 1, 2 do
			Landmarks.lamp(parent, Layout.point(s, side * (HALF_ROAD + 2.5)), lit)
		end
		index += 1
		s += step
	end
end

---------------------------------------------------------------------------
-- Ground, road and cliffs

function Road.ground(parent: Instance, s0: number, s1: number, style: Style)
	slab(parent, "Ground", s0, s1, -HALF, HALF, GROUND_TOP, 4, style.ground, style.groundMat)
	slab(parent, "Road", s0, s1, -HALF_ROAD, HALF_ROAD, ROAD_TOP, 1, style.road, style.roadMat)
	for side = -1, 1, 2 do
		local x = side * (HALF_ROAD + 0.6)
		slab(
			parent,
			"Curb",
			s0,
			s1,
			x - 0.6,
			x + 0.6,
			0.45,
			1.2,
			style.edge,
			Enum.Material.SmoothPlastic
		)
	end
end

-- Stepped rock walls on both sides; height grows towards the volcano.
function Road.cliffs(
	parent: Instance,
	s0: number,
	s1: number,
	style: Style,
	height: number,
	seed: number
)
	local random = Random.new(seed)
	local s = s0
	while s < s1 - 1 do
		local length = math.min(random:NextNumber(40, 70), s1 - s)
		for side = -1, 1, 2 do
			local h = height * random:NextNumber(0.85, 1.15)
			local inner = HALF
			local outer = HALF + 70
			local x0 = if side < 0 then -outer else inner
			local x1 = if side < 0 then -inner else outer
			slab(parent, "Cliff", s, s + length, x0, x1, h, h + 6, style.rock, style.rockMat)
			-- lower terrace in front of the wall
			local tx0 = if side < 0 then -inner - 0.01 else inner - 14
			local tx1 = if side < 0 then -inner + 14 else inner + 0.01
			slab(
				parent,
				"Terrace",
				s,
				s + length,
				tx0,
				tx1,
				h * 0.35,
				h * 0.35 + 4,
				style.rock,
				style.rockMat
			)
			if style.cliffTop then
				slab(
					parent,
					"CliffTop",
					s,
					s + length,
					x0,
					x1,
					h + 1,
					1,
					style.cliffTop,
					Enum.Material.Grass
				)
				slab(
					parent,
					"TerraceTop",
					s,
					s + length,
					tx0,
					tx1,
					h * 0.35 + 1,
					1,
					style.cliffTop,
					Enum.Material.Grass
				)
			end
		end
		s += length
	end
end

-- Waterfall pouring down a cliff face at s, side -1 (left) or 1 (right).
function Road.waterfall(parent: Instance, s: number, side: number, height: number)
	local x = side * (HALF - 14.6) -- in front of the lower terrace
	local fall = Kit.part({
		name = "Waterfall",
		size = Vector3.new(1, height, 12),
		cframe = CFrame.new(x, height / 2, -s),
		color = Color3.fromRGB(110, 190, 255),
		material = Enum.Material.Glass,
		transparency = 0.25,
		collide = false,
		query = false,
		castShadow = false,
		parent = parent,
	})
	local mist = Instance.new("ParticleEmitter")
	mist.Color = ColorSequence.new(Color3.fromRGB(220, 240, 255))
	mist.Rate = 18
	mist.Speed = NumberRange.new(3, 6)
	mist.Lifetime = NumberRange.new(1, 2)
	mist.Size = NumberSequence.new(2.5, 0)
	mist.Transparency = NumberSequence.new(0.4, 1)
	mist.EmissionDirection = Enum.NormalId.Bottom
	mist.Parent = fall
	-- pool and stream at the foot
	Kit.cylinder(
		"Pool",
		CFrame.new(x - side * 12, -0.15, -s),
		26,
		0.4,
		Color3.fromRGB(90, 170, 240),
		Enum.Material.Glass,
		parent
	).Transparency =
		0.2
end

-- Big round "stone potato" boulder (concept art: potato-shaped rocks on the cliffs).
function Road.potatoRock(parent: Instance, position: Vector3, size: number, seed: number)
	local random = Random.new(seed)
	local m = Kit.model("PotatoRock", parent)
	local body = ball(
		m,
		"Body",
		Vector3.new(1.25, 1, 1) * size,
		CFrame.new(position + Vector3.new(0, size * 0.42, 0))
			* CFrame.Angles(0, random:NextNumber(0, 6), 0.15),
		Color3.fromRGB(205, 150, 75),
		Enum.Material.Sandstone
	)
	for _ = 1, 5 do
		local dir = Vector3.new(
			random:NextNumber(-1, 1),
			random:NextNumber(0, 1),
			random:NextNumber(-1, 1)
		).Unit
		ball(
			m,
			"Spot",
			Vector3.new(1, 1, 1) * size * 0.12,
			CFrame.new(body.Position + dir * size * 0.47),
			Color3.fromRGB(150, 100, 50),
			Enum.Material.Sandstone
		)
	end
end

---------------------------------------------------------------------------
-- Arches

-- Arch across the road at s. Text on both faces so it reads coming and going.
function Road.arch(
	parent: Instance,
	s: number,
	title: string?,
	style: Style,
	height: number?
): Model
	local m = Kit.model("Arch", parent)
	local h = height or 30
	local span = HALF_ROAD + 6
	for side = -1, 1, 2 do
		box(
			m,
			"Pillar",
			Vector3.new(6, h, 6),
			CFrame.new(side * span, h / 2, -s),
			style.arch,
			style.archMat
		)
		box(
			m,
			"PillarCap",
			Vector3.new(8, 2, 8),
			CFrame.new(side * span, h + 1, -s),
			style.arch:Lerp(Color3.new(1, 1, 1), 0.25),
			style.archMat
		)
		neon(m, "PillarGlow", Vector3.new(6.4, 1, 6.4), CFrame.new(side * span, 3, -s), style.glow)
	end
	box(
		m,
		"Beam",
		Vector3.new(span * 2 + 6, 5, 5),
		CFrame.new(0, h + 2.5, -s),
		style.arch,
		style.archMat
	)
	neon(m, "BeamGlow", Vector3.new(span * 2 - 6, 0.6, 5.4), CFrame.new(0, h - 0.2, -s), style.glow)
	if title then
		local board = box(
			m,
			"Sign",
			Vector3.new(40, 8, 1),
			CFrame.new(0, h + 7, -s),
			Kit.Palette.Ink,
			Enum.Material.SmoothPlastic
		)
		box(
			m,
			"SignFrame",
			Vector3.new(41.2, 9.2, 0.8),
			CFrame.new(0, h + 7, -s),
			style.glow,
			Enum.Material.Metal
		)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local label =
				Kit.text(board, { text = title, face = face, color = style.glow, stroke = true })
			label.FontFace =
				Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
		end
	end
	return m
end

---------------------------------------------------------------------------
-- Zone scenery

local function barn(parent: Instance, cf: CFrame)
	local m = Kit.model("Barn", parent)
	local red = Color3.fromRGB(190, 45, 40)
	local white = Color3.fromRGB(250, 245, 235)
	box(
		m,
		"Walls",
		Vector3.new(30, 18, 24),
		cf * CFrame.new(0, 9, 0),
		red,
		Enum.Material.WoodPlanks
	)
	for side = -1, 1, 2 do
		Kit.wedge({
			name = "Roof",
			size = Vector3.new(32, 10, 13),
			cframe = cf
				* CFrame.new(0, 23, side * 6.5)
				* CFrame.Angles(0, if side < 0 then 0 else math.pi, 0),
			color = Color3.fromRGB(70, 60, 60),
			material = Enum.Material.Slate,
			parent = m,
		})
	end
	box(
		m,
		"Door",
		Vector3.new(10, 12, 0.6),
		cf * CFrame.new(0, 6, -12.2),
		Color3.fromRGB(120, 30, 25),
		Enum.Material.WoodPlanks
	)
	box(
		m,
		"DoorX",
		Vector3.new(0.8, 15, 0.4),
		cf * CFrame.new(0, 6, -12.6) * CFrame.Angles(0, 0, 0.7),
		white
	)
	box(
		m,
		"DoorX",
		Vector3.new(0.8, 15, 0.4),
		cf * CFrame.new(0, 6, -12.6) * CFrame.Angles(0, 0, -0.7),
		white
	)
	box(m, "Trim", Vector3.new(30.4, 0.8, 24.4), cf * CFrame.new(0, 18, 0), white)
	box(m, "Loft", Vector3.new(5, 5, 0.6), cf * CFrame.new(0, 21, -12.2), white)
end

local function windmill(parent: Instance, cf: CFrame, seed: number)
	local m = Kit.model("Windmill", parent)
	Kit.cylinder(
		"Tower",
		cf * CFrame.new(0, 12, 0),
		9,
		24,
		Color3.fromRGB(235, 225, 205),
		Enum.Material.Plaster,
		m
	)
	box(
		m,
		"Cap",
		Vector3.new(9, 4, 9),
		cf * CFrame.new(0, 26, 0),
		Color3.fromRGB(150, 60, 45),
		Enum.Material.WoodPlanks
	)
	local hub = cf * CFrame.new(0, 24, -5.5)
	local angle = seed * 0.7
	-- the blades turn on the client (WorldAnimator spins models tagged "Spin")
	local blades = Kit.model("Blades", m)
	for i = 0, 3 do
		box(
			blades,
			"Blade",
			Vector3.new(3, 14, 0.4),
			hub * CFrame.Angles(0, 0, angle + i * math.pi / 2) * CFrame.new(0, 7.5, 0),
			Color3.fromRGB(245, 240, 230),
			Enum.Material.Fabric
		)
	end
	blades.WorldPivot = hub
	blades:SetAttribute("SpinSpeed", 0.7)
	blades:SetAttribute("SpinAxis", Vector3.new(0, 0, 1))
	CollectionService:AddTag(blades, "Spin")
end

local function field(parent: Instance, center: Vector3, seed: number)
	local m = Kit.model("Field", parent)
	local random = Random.new(seed)
	box(
		m,
		"Soil",
		Vector3.new(28, 0.6, 22),
		CFrame.new(center + Vector3.new(0, 0, 0)),
		Color3.fromRGB(120, 80, 50),
		Enum.Material.Ground
	)
	local crop = if random:NextNumber() < 0.5
		then Color3.fromRGB(240, 200, 60)
		else Color3.fromRGB(90, 180, 60)
	for row = -2, 2 do
		box(
			m,
			"Crop",
			Vector3.new(24, 1.6, 2),
			CFrame.new(center + Vector3.new(0, 1, row * 4)),
			crop,
			Enum.Material.Grass
		)
	end
	Landmarks.fence(m, center + Vector3.new(-15, 0, -12), center + Vector3.new(15, 0, -12))
	Landmarks.fence(m, center + Vector3.new(-15, 0, 12), center + Vector3.new(15, 0, 12))
end

local function hayBale(parent: Instance, position: Vector3)
	Kit.cylinder(
		"HayBale",
		CFrame.new(position + Vector3.new(0, 2, 0)) * CFrame.Angles(math.pi / 2, 0, 0),
		4,
		4,
		Color3.fromRGB(230, 195, 90),
		Enum.Material.Fabric,
		parent
	)
end

local function lollipop(parent: Instance, position: Vector3, seed: number)
	local random = Random.new(seed)
	local colors = {
		Color3.fromRGB(255, 90, 160),
		Color3.fromRGB(120, 200, 255),
		Color3.fromRGB(255, 220, 80),
		Color3.fromRGB(160, 110, 255),
	}
	local h = random:NextNumber(10, 18)
	local m = Kit.model("Lollipop", parent)
	box(
		m,
		"Stick",
		Vector3.new(0.8, h, 0.8),
		CFrame.new(position + Vector3.new(0, h / 2, 0)),
		Color3.new(1, 1, 1)
	)
	Kit.cylinder(
		"Candy",
		CFrame.new(position + Vector3.new(0, h + 3, 0))
			* CFrame.Angles(math.pi / 2, random:NextNumber(0, 6), 0),
		8,
		1.4,
		colors[random:NextInteger(1, #colors)],
		Enum.Material.SmoothPlastic,
		m
	)
	Kit.cylinder(
		"Swirl",
		CFrame.new(position + Vector3.new(0, h + 3, 0)) * CFrame.Angles(math.pi / 2, 0, 0),
		4.5,
		1.6,
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		m
	)
end

local function candyCane(parent: Instance, position: Vector3, seed: number)
	local m = Kit.model("CandyCane", parent)
	for i = 0, 7 do
		box(
			m,
			"Stripe",
			Vector3.new(1.6, 1.6, 1.6),
			CFrame.new(position + Vector3.new(0, 0.8 + i * 1.6, 0)),
			if (i + seed) % 2 == 0 then Color3.fromRGB(235, 40, 60) else Color3.new(1, 1, 1)
		)
	end
	local hook = { Vector3.new(1.6, 12, 0), Vector3.new(3.2, 12, 0), Vector3.new(3.2, 10.4, 0) }
	for i, offset in hook do
		box(
			m,
			"Hook",
			Vector3.new(1.6, 1.6, 1.6),
			CFrame.new(position + offset),
			if (i + seed) % 2 == 0 then Color3.fromRGB(235, 40, 60) else Color3.new(1, 1, 1)
		)
	end
end

local function gumdrop(parent: Instance, position: Vector3, seed: number)
	local random = Random.new(seed)
	local colors = {
		Color3.fromRGB(255, 80, 120),
		Color3.fromRGB(90, 220, 140),
		Color3.fromRGB(255, 170, 60),
		Color3.fromRGB(140, 120, 255),
	}
	local size = random:NextNumber(5, 9)
	ball(
		parent,
		"Gumdrop",
		Vector3.new(size, size * 0.9, size),
		CFrame.new(position + Vector3.new(0, size * 0.3, 0)),
		colors[random:NextInteger(1, #colors)],
		Enum.Material.Glass
	).Transparency =
		0.1
end

local function cottonTree(parent: Instance, position: Vector3, seed: number)
	local random = Random.new(seed)
	local m = Kit.model("CottonCandyTree", parent)
	local h = random:NextNumber(7, 11)
	box(
		m,
		"Trunk",
		Vector3.new(1.4, h, 1.4),
		CFrame.new(position + Vector3.new(0, h / 2, 0)),
		Color3.fromRGB(250, 235, 245)
	)
	local pink = if random:NextNumber() < 0.5
		then Color3.fromRGB(255, 160, 210)
		else Color3.fromRGB(170, 210, 255)
	for i = 0, 2 do
		ball(
			m,
			"Fluff",
			Vector3.new(9, 7, 9) * (1 - i * 0.2),
			CFrame.new(
				position
					+ Vector3.new(random:NextNumber(-2, 2), h + 1 + i * 3, random:NextNumber(-2, 2))
			),
			pink,
			Enum.Material.Fabric
		)
	end
end

local function mushroom(parent: Instance, position: Vector3, seed: number, scale: number?)
	local random = Random.new(seed)
	local k = (scale or 1) * random:NextNumber(0.8, 1.5)
	local m = Kit.model("Mushroom", parent)
	local glow = if random:NextNumber() < 0.5
		then Color3.fromRGB(190, 90, 255)
		else Color3.fromRGB(80, 220, 255)
	local stem = 8 * k
	Kit.cylinder(
		"Stem",
		CFrame.new(position + Vector3.new(0, stem / 2, 0)),
		2.6 * k,
		stem,
		Color3.fromRGB(235, 225, 245),
		Enum.Material.SmoothPlastic,
		m
	)
	local cap = ball(
		m,
		"Cap",
		Vector3.new(12, 6, 12) * k,
		CFrame.new(position + Vector3.new(0, stem + 1.2 * k, 0)),
		glow,
		Enum.Material.Neon
	)
	cap.Transparency = 0.05
	for _ = 1, 4 do
		local a = random:NextNumber(0, math.pi * 2)
		ball(
			m,
			"Dot",
			Vector3.new(1.6, 1.6, 1.6) * k,
			CFrame.new(
				cap.Position + Vector3.new(math.cos(a) * 3.5 * k, 2.2 * k, math.sin(a) * 3.5 * k)
			),
			Color3.new(1, 1, 1),
			Enum.Material.SmoothPlastic
		)
	end
	if (scale or 1) > 1 then -- only the big mushrooms light up the ground
		local light = Instance.new("PointLight")
		light.Color = glow
		light.Range = 22
		light.Brightness = 1.5
		light.Shadows = false
		light.Parent = cap
	end
end

local function jungleTree(parent: Instance, position: Vector3, seed: number)
	local random = Random.new(seed)
	local m = Kit.model("JungleTree", parent)
	local h = random:NextNumber(18, 28)
	box(
		m,
		"Trunk",
		Vector3.new(2.6, h, 2.6),
		CFrame.new(position + Vector3.new(0, h / 2, 0)),
		Color3.fromRGB(110, 80, 50),
		Enum.Material.Wood
	)
	for i = 0, 3 do
		local a = i * math.pi / 2 + random:NextNumber(-0.3, 0.3)
		box(
			m,
			"Canopy",
			Vector3.new(12, 3, 12),
			CFrame.new(
				position
					+ Vector3.new(math.cos(a) * 4, h + random:NextNumber(-1, 1.5), math.sin(a) * 4)
			)
				* CFrame.Angles(random:NextNumber(-0.2, 0.2), a, random:NextNumber(-0.2, 0.2)),
			if i % 2 == 0 then Color3.fromRGB(50, 150, 55) else Color3.fromRGB(70, 175, 60),
			Enum.Material.Grass
		)
	end
	for _ = 1, 3 do
		local vineLen = random:NextNumber(6, 12)
		box(
			m,
			"Vine",
			Vector3.new(0.4, vineLen, 0.4),
			CFrame.new(
				position
					+ Vector3.new(
						random:NextNumber(-6, 6),
						h - vineLen / 2,
						random:NextNumber(-6, 6)
					)
			),
			Color3.fromRGB(60, 130, 50),
			Enum.Material.Grass
		)
	end
end

local function bush(parent: Instance, position: Vector3, color: Color3, size: number)
	ball(
		parent,
		"Bush",
		Vector3.new(size * 1.3, size, size * 1.3),
		CFrame.new(position + Vector3.new(0, size * 0.35, 0)),
		color,
		Enum.Material.Grass
	)
end

local function lavaPool(parent: Instance, position: Vector3, size: number)
	local pool = Kit.cylinder(
		"LavaPool",
		CFrame.new(position + Vector3.new(0, -0.1, 0)),
		size,
		0.3,
		Color3.fromRGB(255, 100, 20),
		Enum.Material.Neon,
		parent
	)
	pool.CanCollide = false
	local fire = Instance.new("Fire")
	fire.Size = size * 0.4
	fire.Heat = 8
	fire.Color = Color3.fromRGB(255, 120, 30)
	fire.SecondaryColor = Color3.fromRGB(255, 220, 80)
	fire.Parent = pool
end

-- Themed scenery for one zone (sides of the road only).
function Road.scenery(parent: Instance, zone: string, s0: number, s1: number, seed: number)
	local random = Random.new(seed)
	local style = Road.STYLE[zone]
	local count = 26
	if zone == "Farm" then
		barn(parent, CFrame.lookAt(Layout.point(s0 + 80, -115), Layout.point(s0 + 80, 0)))
		windmill(
			parent,
			CFrame.lookAt(Layout.point(s0 + 230, -140), Layout.point(s0 + 230, 0)),
			seed
		)
		Road.reserve(Layout.point(s0 + 80, -115), 26)
		Road.reserve(Layout.point(s0 + 230, -140), 14)
		for i = 0, 2 do
			field(parent, Layout.point(s0 + 60 + i * 80, 110), seed + i)
			Road.reserve(Layout.point(s0 + 60 + i * 80, 110), 22)
		end
		for _ = 1, 10 do
			hayBale(parent, Road.sidePoint(random, s0, s1))
		end
		for _ = 1, 16 do
			Landmarks.voxelTree(parent, Road.sidePoint(random, s0, s1), random:NextNumber(0.9, 1.3))
		end
		count = 0
	elseif zone == "Candy" then
		for i = 1, count do
			local p = Road.sidePoint(random, s0, s1)
			local kind = i % 4
			if kind == 0 then
				lollipop(parent, p, seed + i)
			elseif kind == 1 then
				candyCane(parent, p, i)
			elseif kind == 2 then
				gumdrop(parent, p, seed + i)
			else
				cottonTree(parent, p, seed + i)
			end
		end
		count = 0
	elseif zone == "Mushroom" then
		for i = 1, count do
			mushroom(
				parent,
				Road.sidePoint(random, s0, s1),
				seed + i,
				if i % 5 == 0 then 1.8 else 1
			)
		end
		count = 0
	elseif zone == "Jungle" then
		for i = 1, count do
			local p = Road.sidePoint(random, s0, s1)
			if i % 3 == 0 then
				bush(parent, p, Color3.fromRGB(60, 150, 55), random:NextNumber(4, 7))
			else
				jungleTree(parent, p, seed + i)
			end
		end
		-- green arches over the road (concept art)
		for k = 1, 3 do
			Road.arch(parent, s0 + k * 75, nil, style, 24)
		end
		count = 0
	elseif zone == "Frozen" then
		for k = 1, 2 do
			Road.arch(parent, s0 + k * 100, nil, style, 26)
		end
		-- snowmen
		for _ = 1, 3 do
			local p = Road.sidePoint(random, s0, s1)
			for j, size in { 6, 4.5, 3 } do
				ball(
					parent,
					"Snowman",
					Vector3.new(size, size, size),
					CFrame.new(p + Vector3.new(0, ({ 3, 7.5, 11 })[j], 0)),
					Color3.new(1, 1, 1),
					Enum.Material.Snow
				)
			end
		end
	elseif zone == "Volcano" then
		for _ = 1, 8 do
			lavaPool(parent, Road.sidePoint(random, s0, s1), random:NextNumber(10, 18))
		end
	end
	for i = 1, count do
		Landmarks.worldProp(parent, Road.sidePoint(random, s0, s1), zone, seed + i)
	end
end

return Road
