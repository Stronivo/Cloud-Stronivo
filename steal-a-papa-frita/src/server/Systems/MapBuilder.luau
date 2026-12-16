--!strict
-- Builds the whole map from code into Workspace.PapaMap: one long road (see
-- Shared/Layout). Home at the front (entrance, 8 bases, the shop belt down the
-- middle, plaza, the big PAPA FRITA gate), then the zones one after another,
-- each behind its own arch, with the volcano at the very end. Other systems read
-- the references exposed here (only after every init() has run).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Worlds = require(Shared.Config.Worlds)
local PapaModels = require(Shared.PapaModels)
local Papas = require(Shared.Config.Papas)
local Base = require(script.Parent.Parent.Map.Base)
local Kit = require(script.Parent.Parent.Map.Kit)
local Landmarks = require(script.Parent.Parent.Map.Landmarks)
local Road = require(script.Parent.Parent.Map.Road)
local Biomes = require(script.Parent.Parent.Map.Biomes)

export type PlotRefs = Base.PlotRefs

export type ConveyorRefs = {
	world: string,
	points: { Vector3 },
	folder: Folder,
}

export type FamilySpot = { zone: string, cframe: CFrame }

local MapBuilder = {
	root = (nil :: any) :: Folder,
	plots = {} :: { PlotRefs },
	conveyors = {} :: { [string]: ConveyorRefs },
	gates = {} :: { BasePart }, -- speed track gates (none on the road map)
	worldSpawns = {} :: { [string]: CFrame }, -- start of each zone (debug teleport)
	familySpots = {} :: { FamilySpot },
	secretSpots = {} :: { CFrame },
	fantasmaSpot = CFrame.identity,
	papoiButton = (nil :: any) :: BasePart,
	boards = {} :: { [string]: Frame },
	papaFolder = (nil :: any) :: Folder, -- runtime papa models (conveyors, bases, carried)
}

-- Palette
local GOLD = Color3.fromRGB(255, 194, 26)
local KETCHUP = Color3.fromRGB(226, 50, 31)
local CREAM = Color3.fromRGB(255, 244, 222)
local WOOD = Color3.fromRGB(150, 100, 58)

local HALF_ROAD = Layout.ROAD_WIDTH / 2

local function part(props: Kit.PartProps): Part
	return Kit.part(props)
end

local function folder(name: string, parent: Instance): Folder
	return Kit.folder(name, parent)
end

local function heavyText(
	target: BasePart,
	text: string,
	face: Enum.NormalId,
	color: Color3
): TextLabel
	local label = Kit.text(target, { text = text, face = face, color = color, stroke = true })
	label.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
	return label
end

local function addPrompt(
	target: BasePart,
	actionText: string,
	objectText: string,
	holdDuration: number?,
	distance: number?
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.HoldDuration = holdDuration or 0
	prompt.MaxActivationDistance = distance or 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = target
	return prompt
end

-- A Papa statue standing on a glowing pedestal (feet on `cf`).
local function statue(parent: Instance, cf: CFrame, id: string, scale: number)
	local def = Papas.get(id)
	if not def then
		return
	end
	Kit.cylinder(
		"Pedestal",
		cf * CFrame.new(0, 2, 0),
		5 * scale,
		4,
		Color3.fromRGB(235, 225, 205),
		Enum.Material.Marble,
		parent
	)
	Kit.cylinder(
		"PedestalGlow",
		cf * CFrame.new(0, 4.2, 0),
		5.4 * scale,
		0.4,
		GOLD,
		Enum.Material.Neon,
		parent
	)
	local model = PapaModels.build(def, { scale = scale, effects = false })
	model.Name = "Statue"
	model:PivotTo(cf * CFrame.new(0, 4.4 + PapaModels.FOOT_OFFSET * def.scale * scale, 0))
	model.Parent = parent
end

---------------------------------------------------------------------------
-- Home

-- Shop belt: a long loop down the middle of the road between the bases.
local function buildConveyor(parent: Instance, world: string, points: { Vector3 })
	local f = folder("Conveyor_" .. world, parent)
	for i, a in points do
		local b = points[i % #points + 1]
		local mid = (a + b) / 2
		local length = (b - a).Magnitude + 9
		local belt = part({
			name = "Belt",
			size = Vector3.new(9, 1, length),
			cframe = CFrame.lookAt(mid, b) - Vector3.new(0, 1, 0),
			color = Color3.fromRGB(40, 40, 45),
			material = Enum.Material.Metal,
			parent = f,
		})
		belt:SetAttribute("ConveyorBelt", world)
		for side = -1, 1, 2 do
			part({
				name = "Rail",
				size = Vector3.new(0.8, 1.4, length),
				cframe = belt.CFrame * CFrame.new(side * 4.9, 0.5, 0),
				color = GOLD,
				material = Enum.Material.Metal,
				castShadow = false,
				parent = f,
			})
		end
	end
	-- glowing discs along the belt (concept art: Papas on lit rings down the road)
	for i, a in points do
		local b = points[i % #points + 1]
		local length = (b - a).Magnitude
		local d = 12
		while d < length - 6 do
			local p = a:Lerp(b, d / length)
			Kit.cylinder(
				"Disc",
				CFrame.new(p.X, 0.05, p.Z),
				7,
				0.2,
				Color3.fromRGB(255, 220, 90),
				Enum.Material.SmoothPlastic,
				f
			)
			d += 24
		end
	end
	local startArch = part({
		name = "StartArch",
		size = Vector3.new(14, 2, 1.5),
		cframe = CFrame.new(points[1] + Vector3.new(0, 9, 0)),
		color = KETCHUP,
		parent = f,
	})
	heavyText(startArch, "FRESH PAPAS", Enum.NormalId.Front, CREAM)
	heavyText(startArch, "FRESH PAPAS", Enum.NormalId.Back, CREAM)
	for side = -1, 1, 2 do
		part({
			name = "ArchLeg",
			size = Vector3.new(1.2, 9, 1.2),
			cframe = CFrame.new(points[1] + Vector3.new(side * 6.5, 3.5, 0)),
			color = KETCHUP,
			parent = f,
		})
	end
	MapBuilder.conveyors[world] = { world = world, points = points, folder = f }
end

-- Big wooden PAPA FRITA board with a crown (entrance of the map).
local function titleBoard(parent: Instance, cf: CFrame)
	local m = Kit.model("TitleBoard", parent)
	for side = -1, 1, 2 do
		part({
			name = "Post",
			size = Vector3.new(2, 16, 2),
			cframe = cf * CFrame.new(side * 9, 8, 0),
			color = Color3.fromRGB(110, 70, 40),
			material = Enum.Material.Wood,
			parent = m,
		})
	end
	local board = part({
		name = "Board",
		size = Vector3.new(22, 11, 1.2),
		cframe = cf * CFrame.new(0, 11, 0),
		color = WOOD,
		material = Enum.Material.WoodPlanks,
		parent = m,
	})
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		heavyText(board, "PAPA\nFRITA", face, GOLD)
	end
	-- crown
	part({
		name = "CrownBase",
		size = Vector3.new(7, 1.6, 1.4),
		cframe = cf * CFrame.new(0, 17.5, 0),
		color = GOLD,
		material = Enum.Material.Metal,
		parent = m,
	})
	for i = -1, 1 do
		part({
			name = "CrownTip",
			size = Vector3.new(1.4, 2.4, 1.4),
			cframe = cf * CFrame.new(i * 2.8, 19.4, 0) * CFrame.Angles(0, 0, math.rad(45)),
			color = GOLD,
			material = Enum.Material.Metal,
			parent = m,
		})
	end
end

-- The big gate between Home and the first zone, two giant Papas beside it.
local function mainGate(parent: Instance)
	local s = Layout.HOME_END
	local gate = Road.arch(parent, s, "PAPA FRITA", Road.STYLE.Home, 30)
	gate.Name = "MainGate"
	part({
		name = "Crown",
		size = Vector3.new(12, 3, 2),
		cframe = CFrame.new(0, 47, -s),
		color = GOLD,
		material = Enum.Material.Metal,
		parent = gate,
	})
	for i = -1, 1 do
		part({
			name = "CrownTip",
			size = Vector3.new(2.4, 2.4, 2),
			cframe = CFrame.new(i * 4.5, 49.5, -s) * CFrame.Angles(0, 0, math.rad(45)),
			color = GOLD,
			material = Enum.Material.Metal,
			parent = gate,
		})
	end
	for side = -1, 1, 2 do
		statue(
			parent,
			CFrame.lookAt(Layout.point(s - 6, side * 40), Layout.point(s - 60, side * 40)),
			Papas.STATUE,
			4
		)
	end
end

-- The plaza in front of the main gate: a round fountain on the road with a giant,
-- animated Papa Frita mascot in the middle (the client animates PapaMap.Home.Mascot).
local PLAZA_S = 500

local function buildPlaza(parent: Instance)
	local f = folder("Plaza", parent)
	local center = Layout.point(PLAZA_S, 0)
	-- paving over the road and meadow (top 0.15, above the road)
	part({
		name = "Paving",
		size = Vector3.new(76, 0.3, 96),
		cframe = CFrame.new(center.X, 0, center.Z),
		color = Color3.fromRGB(232, 222, 200),
		material = Enum.Material.Cobblestone,
		parent = f,
	})
	Kit.cylinder(
		"PavingRing",
		CFrame.new(center.X, 0.17, center.Z),
		40,
		0.1,
		Color3.fromRGB(205, 160, 90),
		Enum.Material.Pavement,
		f
	)
	-- fountain basin
	Kit.cylinder(
		"Basin",
		CFrame.new(center.X, 1.2, center.Z),
		26,
		2.4,
		Color3.fromRGB(240, 235, 225),
		Enum.Material.Marble,
		f
	)
	local water = Kit.cylinder(
		"Water",
		CFrame.new(center.X, 2.3, center.Z),
		23,
		0.4,
		Color3.fromRGB(90, 175, 245),
		Enum.Material.Glass,
		f
	)
	water.Transparency = 0.2
	water.CanCollide = false
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local p = center + Vector3.new(math.cos(a) * 10, 3, math.sin(a) * 10)
		local jet = part({
			name = "Jet",
			size = Vector3.new(0.6, 0.6, 0.6),
			cframe = CFrame.new(p),
			color = Color3.fromRGB(200, 235, 255),
			material = Enum.Material.Glass,
			transparency = 0.5,
			collide = false,
			parent = f,
		})
		local spray = Instance.new("ParticleEmitter")
		spray.Color = ColorSequence.new(Color3.fromRGB(210, 240, 255))
		spray.Size = NumberSequence.new(0.5, 0.1)
		spray.Transparency = NumberSequence.new(0.2, 1)
		spray.Lifetime = NumberRange.new(0.8, 1.1)
		spray.Speed = NumberRange.new(12, 14)
		spray.SpreadAngle = Vector2.new(4, 4)
		spray.Acceleration = Vector3.new(0, -30, 0)
		spray.Rate = 25
		spray.EmissionDirection = Enum.NormalId.Top
		spray.Parent = jet
	end
	-- pedestal and the giant mascot
	Kit.cylinder(
		"MascotPedestal",
		CFrame.new(center.X, 5, center.Z),
		12,
		6,
		Color3.fromRGB(245, 240, 230),
		Enum.Material.Marble,
		f
	)
	Kit.cylinder(
		"MascotGlow",
		CFrame.new(center.X, 8.15, center.Z),
		12.6,
		0.3,
		GOLD,
		Enum.Material.Neon,
		f
	)
	local def = Papas.get(Papas.STATUE)
	if def then
		local scale = 9
		local mascot = PapaModels.build(def, { scale = scale, effects = false })
		mascot.Name = "Mascot"
		mascot.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- seen from the whole Home area
		mascot:SetAttribute("MascotScale", scale)
		-- faces the bases and the entrance (+Z)
		mascot:PivotTo(
			CFrame.lookAt(center, center + Vector3.new(0, 0, 1))
				* CFrame.new(0, 8.3 + PapaModels.FOOT_OFFSET * def.scale * scale, 0)
		)
		mascot.Parent = parent
	end
	-- benches and planters round the plaza
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		local p = center + Vector3.new(math.cos(a) * 30, 0, math.sin(a) * 38)
		Landmarks.flowerBed(f, p, 40 + i)
	end
end

local function buildHome(parent: Instance)
	local home = folder("Home", parent)
	local style = Road.STYLE.Home
	Road.ground(home, Layout.FRONT, Layout.HOME_END, style)
	Road.cliffs(home, Layout.FRONT, Layout.HOME_END, style, 36, 3)
	for _, spec in { { 120, -1 }, { 330, 1 }, { 250, -1 } } do
		Road.waterfall(home, spec[1], spec[2], 34)
	end

	-- Spawn (players are moved into their own base once it is assigned)
	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Name = "HubSpawn"
	spawnLocation.Anchored = true
	spawnLocation.Size = Vector3.new(14, 1, 14)
	spawnLocation.CFrame = CFrame.new(Layout.SPAWN - Vector3.new(0, 2.6, 0))
	spawnLocation.Color = GOLD
	spawnLocation.Material = Enum.Material.SmoothPlastic
	spawnLocation.Duration = 0
	spawnLocation.Neutral = true
	spawnLocation.Parent = home
	MapBuilder.worldSpawns.Home = CFrame.lookAt(Layout.SPAWN, Layout.SPAWN + Vector3.new(0, 0, -1))

	-- Entrance: a stream across the front with a wooden bridge, two title boards
	local entrance = folder("Entrance", home)
	part({
		name = "Stream",
		size = Vector3.new(Layout.HALF_WIDTH * 2, 0.4, 12),
		cframe = CFrame.new(0, -0.15, -(Layout.FRONT + 12)),
		color = Color3.fromRGB(90, 170, 240),
		material = Enum.Material.Glass,
		transparency = 0.2,
		collide = false,
		parent = entrance,
	})
	part({
		name = "Bridge",
		size = Vector3.new(HALF_ROAD * 2 - 6, 1, 18),
		cframe = CFrame.new(0, 0.2, -(Layout.FRONT + 12)),
		color = Color3.fromRGB(160, 110, 70),
		material = Enum.Material.WoodPlanks,
		parent = entrance,
	})
	for side = -1, 1, 2 do
		titleBoard(
			entrance,
			CFrame.lookAt(Layout.point(-44, side * 48), Layout.point(-80, side * 48))
		)
	end
	-- invisible wall at the front edge
	part({
		name = "EdgeWall",
		size = Vector3.new(Layout.HALF_WIDTH * 2, 80, 2),
		cframe = CFrame.new(0, 40, -(Layout.FRONT - 1)),
		transparency = 1,
		castShadow = false,
		parent = entrance,
	})

	-- Shop belt down the middle, between the rows of bases
	local s0, s1 = 40, Layout.PLOT_FIRST_S + 3 * Layout.PLOT_SPACING + 40
	buildConveyor(home, "Shop", {
		Layout.point(s0, -6, 1.5),
		Layout.point(s1, -6, 1.5),
		Layout.point(s1, 6, 1.5),
		Layout.point(s0, 6, 1.5),
	})

	-- Front: Shop on the right, Rebirth on the left (facing the road)
	local landmarks = folder("Landmarks", home)
	local function facingRoad(s: number, side: number): CFrame
		local position = Layout.point(s, side * (HALF_ROAD + 10))
		return CFrame.lookAt(position, Layout.point(s, 0))
	end
	Landmarks.shop(landmarks, facingRoad(-8, 1))
	Landmarks.rebirth(landmarks, facingRoad(-8, -1))
	buildPlaza(home)
	-- Plaza before the main gate: Collection (Papas City) and Leaderboards
	Landmarks.city(landmarks, facingRoad(500, -1))
	MapBuilder.boards = Landmarks.leaderboards(landmarks, facingRoad(500, 1))

	-- Lamps along the road, flower beds and trees behind the bases
	local scenery = folder("Scenery", home)
	Road.lampRow(scenery, -40, Layout.HOME_END - 10, 36, 3)
	local random = Random.new(5)
	for side = -1, 1, 2 do
		local s = 10
		while s < Layout.HOME_END - 20 do
			Landmarks.voxelTree(
				scenery,
				Layout.point(s + random:NextNumber(-4, 4), side * random:NextNumber(150, 176)),
				random:NextNumber(0.9, 1.3)
			)
			if s > 30 and s < 450 then
				Landmarks.flowerBed(scenery, Layout.point(s + 18, side * 126), math.floor(s))
			end
			s += 36
		end
		Road.potatoRock(scenery, Layout.point(160, side * 215, 31), 18, side + 3)
		Road.potatoRock(scenery, Layout.point(420, side * 220, 31), 22, side + 9)
	end
	mainGate(home)
end

---------------------------------------------------------------------------
-- Secrets

-- Secret 1: a room in a rock outcrop behind a waterfall (left cliff of the Farm).
local function buildCascade(parent: Instance, s: number)
	local secret = folder("Cascada", parent)
	local position = Layout.point(s, -(Layout.HALF_WIDTH - 30))
	-- local -Z points away from the road, into the rock; the opening faces the road (+Z)
	local wallCf = CFrame.lookAt(position, position + Vector3.new(-1, 0, 0))
	local rock = Color3.fromRGB(130, 120, 110)
	for _, spec in
		{
			{ Vector3.new(30, 26, 2), Vector3.new(0, 13, -13) }, -- back
			{ Vector3.new(2, 26, 16), Vector3.new(-14, 13, -6) }, -- left
			{ Vector3.new(2, 26, 16), Vector3.new(14, 13, -6) }, -- right
			{ Vector3.new(30, 2, 16), Vector3.new(0, 25, -6) }, -- roof
			{ Vector3.new(9, 26, 2), Vector3.new(-10.5, 13, 1) }, -- front left
			{ Vector3.new(9, 26, 2), Vector3.new(10.5, 13, 1) }, -- front right
			{ Vector3.new(12, 14, 2), Vector3.new(0, 19, 1) }, -- front lintel
		}
	do
		part({
			name = "CliffWall",
			size = spec[1],
			cframe = wallCf * CFrame.new(spec[2]),
			color = rock,
			material = Enum.Material.Slate,
			parent = secret,
		})
	end
	local fall = part({
		name = "Waterfall",
		size = Vector3.new(12, 24, 1),
		cframe = wallCf * CFrame.new(0, 12, 2.5),
		color = Color3.fromRGB(90, 170, 255),
		material = Enum.Material.Glass,
		transparency = 0.35,
		collide = false,
		query = false,
		parent = secret,
	})
	local splash = Instance.new("ParticleEmitter")
	splash.Color = ColorSequence.new(Color3.fromRGB(200, 230, 255))
	splash.Rate = 30
	splash.Speed = NumberRange.new(2, 5)
	splash.Lifetime = NumberRange.new(0.6, 1)
	splash.Size = NumberSequence.new(1.2, 0)
	splash.Transparency = NumberSequence.new(0.3, 1)
	splash.Parent = fall
	local papoi = part({
		name = "PapoiButton",
		size = Vector3.new(1, 3, 3),
		cframe = wallCf * CFrame.new(0, 2, -11) * CFrame.Angles(0, 0, math.pi / 2),
		color = KETCHUP,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		parent = secret,
	})
	addPrompt(papoi, "Press?", "Mystery button", 0, 8)
	MapBuilder.papoiButton = papoi
	table.insert(MapBuilder.secretSpots, wallCf * CFrame.new(0, 3, -7))
end

-- Secret 2: pyramid in the desert with a loose brick and a room under the floor.
local function buildPyramid(parent: Instance, pyramidCenter: Vector3)
	local f = folder("Pyramid", parent)
	for level = 0, 5 do
		local size = 44 - level * 8
		part({
			name = "PyramidStep",
			size = Vector3.new(size, 4, size),
			cframe = CFrame.new(pyramidCenter + Vector3.new(0, 2 + level * 4, 0)),
			color = Color3.fromRGB(225, 185, 110),
			material = Enum.Material.Sandstone,
			parent = f,
		})
	end
	-- the loose brick faces the road (+X side when the pyramid is left of it)
	local side = if pyramidCenter.X < 0 then 1 else -1
	local function face(along: number, y: number, out: number): Vector3
		return pyramidCenter + Vector3.new(side * out, y, along)
	end
	part({
		name = "LooseBrick",
		size = Vector3.new(2, 6, 6),
		cframe = CFrame.new(face(0, 3, 22.5)),
		color = Color3.fromRGB(215, 175, 100),
		material = Enum.Material.Sandstone,
		collide = false,
		query = false,
		parent = f,
	})
	local roomCenter = pyramidCenter + Vector3.new(0, -14, 0)
	part({
		name = "SecretFloor",
		size = Vector3.new(24, 1, 24),
		cframe = CFrame.new(roomCenter - Vector3.new(0, 0.5, 0)),
		color = Color3.fromRGB(150, 110, 60),
		material = Enum.Material.Sandstone,
		parent = f,
	})
	for _, spec in
		{
			{ Vector3.new(24, 12, 1), Vector3.new(0, 6, 12) },
			{ Vector3.new(24, 12, 1), Vector3.new(0, 6, -12) },
			{ Vector3.new(1, 12, 24), Vector3.new(12, 6, 0) },
			{ Vector3.new(1, 12, 24), Vector3.new(-12, 6, 0) },
		}
	do
		part({
			name = "SecretWall",
			size = spec[1],
			cframe = CFrame.new(roomCenter + spec[2]),
			color = Color3.fromRGB(150, 110, 60),
			material = Enum.Material.Sandstone,
			parent = f,
		})
	end
	local torch = part({
		name = "Torch",
		size = Vector3.new(1, 1, 1),
		cframe = CFrame.new(roomCenter + Vector3.new(0, 8, 0)),
		color = Color3.fromRGB(255, 180, 80),
		material = Enum.Material.Neon,
		collide = false,
		parent = f,
	})
	local light = Instance.new("PointLight")
	light.Range = 24
	light.Brightness = 2
	light.Color = Color3.fromRGB(255, 190, 110)
	light.Parent = torch
	local drop = part({
		name = "SecretDrop",
		size = Vector3.new(6, 6, 6),
		cframe = CFrame.new(face(0, 3, 20)),
		transparency = 1,
		collide = false,
		touch = true,
		parent = f,
	})
	drop:SetAttribute("TeleportTo", roomCenter + Vector3.new(0, 3, 0))
	local exitPad = part({
		name = "SecretExit",
		size = Vector3.new(4, 0.4, 4),
		cframe = CFrame.new(roomCenter + Vector3.new(8, 0.2, 8)),
		color = GOLD,
		material = Enum.Material.Neon,
		touch = true,
		parent = f,
	})
	exitPad:SetAttribute("TeleportTo", face(0, 3, 32))
	-- Ultimate Papa spot in the corner opposite the Forgotten Papa: both prompts use E
	-- and the nearer one wins, so they must not share the spot where the drop lands you.
	table.insert(MapBuilder.secretSpots, CFrame.new(roomCenter + Vector3.new(7, 3, -7)))
	MapBuilder.fantasmaSpot = CFrame.new(roomCenter + Vector3.new(-6, 3, -6))
end

-- Secret 3 and the end of the road: the volcano with stairs up to the crater.
local function buildVolcano(parent: Instance)
	local f = folder("Volcano", parent)
	local center = Layout.point(Layout.ROAD_END + 80, 0)
	local style = Road.STYLE.Volcano
	Road.ground(f, Layout.ROAD_END, Layout.BACK, style)
	Road.cliffs(f, Layout.ROAD_END, Layout.BACK, style, 90, 77)
	-- back wall
	part({
		name = "BackWall",
		size = Vector3.new(Layout.HALF_WIDTH * 2 + 140, 100, 20),
		cframe = CFrame.new(0, 50, -(Layout.BACK + 10)),
		color = style.rock,
		material = style.rockMat,
		parent = f,
	})
	for level = 0, 9 do
		local r = 66 - level * 5.4
		Kit.cylinder(
			"VolcanoRing",
			CFrame.new(center + Vector3.new(0, 3 + level * 6, 0)),
			r * 2,
			6,
			if level % 2 == 0 then Color3.fromRGB(60, 35, 30) else Color3.fromRGB(75, 45, 38),
			Enum.Material.Basalt,
			f
		)
	end
	local craterTop = center + Vector3.new(0, 60, 0)
	local lava = Kit.cylinder(
		"Lava",
		CFrame.new(craterTop + Vector3.new(0, 0.6, 0)),
		18,
		1,
		Color3.fromRGB(255, 100, 20),
		Enum.Material.Neon,
		f
	)
	local fire = Instance.new("Fire")
	fire.Size = 14
	fire.Heat = 18
	fire.Parent = lava
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(70, 60, 60)
	smoke.Size = 20
	smoke.RiseVelocity = 12
	smoke.Opacity = 0.15
	smoke.Parent = lava
	-- lava streams down the sides
	for i = 0, 3 do
		local a = math.rad(30 + i * 90)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		part({
			name = "LavaFlow",
			size = Vector3.new(4, 0.6, 64),
			cframe = CFrame.lookAt(
				center + dir * 36 + Vector3.new(0, 32, 0),
				center + dir * 70 + Vector3.new(0, 2, 0)
			),
			color = Color3.fromRGB(255, 110, 30),
			material = Enum.Material.Neon,
			collide = false,
			castShadow = false,
			parent = f,
		})
	end
	-- stairs spiralling up from the end of the road
	for i = 0, 29 do
		local angle = math.pi / 2 + i * 0.3
		local r = 68 - i * 1.65
		part({
			name = "Stair",
			size = Vector3.new(9, 1, 7),
			cframe = CFrame.new(
				center + Vector3.new(math.cos(angle) * r, 1 + i * 2, math.sin(angle) * r)
			) * CFrame.Angles(0, -angle, 0),
			color = Color3.fromRGB(110, 75, 60),
			material = Enum.Material.Basalt,
			parent = f,
		})
	end
	table.insert(MapBuilder.secretSpots, CFrame.new(craterTop + Vector3.new(5, 3, 0)))
end

---------------------------------------------------------------------------
-- Zones

local FAMILY_LAYOUT = { { 70, -1 }, { 120, 1 }, { 185, -1 }, { 240, 1 } }

local function buildZones(parent: Instance)
	for index, zone in Layout.ZONE_ORDER do
		local def = Worlds.get(zone)
		local style = Road.STYLE[zone]
		if def and style then
			local f = folder("Zone_" .. zone, parent)
			local s0, s1 = Layout.zoneRange(zone)
			Road.ground(f, s0, s1, style)
			Road.cliffs(f, s0, s1, style, 36 + index * 7, index * 13)
			if index > 1 then
				Road.arch(f, s0, string.upper(def.name), style, 30)
			else
				-- first zone: the main gate stands here, add a small sign past it
				Road.arch(f, s0 + 40, string.upper(def.name), style, 22)
			end
			Road.lampRow(f, s0, s1, 50, 4)
			Biomes.centreLine(
				f,
				s0,
				s1,
				if zone == "City"
					then Color3.fromRGB(255, 210, 60)
					else Color3.fromRGB(250, 248, 240)
			)
			if index > 1 then
				Biomes.signpost(f, s0 - 15, 1, "BASE", def.name)
			end
			local nextZone = Layout.ZONE_ORDER[index + 1]
			local nextStyle = nextZone and Road.STYLE[nextZone]
			if nextStyle then
				Biomes.blend(f, s1, style, nextStyle, index * 31)
			end
			if zone == "Farm" then
				Road.reserve(Layout.point(s0 + 150, -(Layout.HALF_WIDTH - 30)), 26)
				Biomes.valley(f, s0, s1, index * 100)
			elseif zone == "City" then
				Biomes.city(f, s0, s1, index * 100)
			elseif zone == "Desert" then
				Road.reserve(Layout.point(s0 + 150, -125), 40)
				Biomes.canyonGate(f, s0)
			elseif zone == "Frozen" then
				Biomes.iceTunnel(f, s0)
			elseif zone == "Volcano" then
				Biomes.lava(f, s0, s1, index * 100)
			end
			-- City has its own skyline instead of random props
			if zone ~= "City" then
				Road.scenery(f, zone, s0, s1, index * 100)
			end
			MapBuilder.worldSpawns[zone] =
				CFrame.lookAt(Layout.point(s0 + 20, 0, 3), Layout.point(s0 + 30, 0, 3))
			for _, spot in FAMILY_LAYOUT do
				local position = Layout.point(s0 + spot[1], spot[2] * (HALF_ROAD + 18))
				table.insert(MapBuilder.familySpots, {
					zone = zone,
					cframe = CFrame.lookAt(position, Vector3.new(0, 0, position.Z)),
				})
			end
			-- stone potatoes up on the cliffs
			for side = -1, 1, 2 do
				Road.potatoRock(
					f,
					Layout.point(s0 + 150, side * 220, (36 + index * 7) * 0.85),
					16 + index * 2,
					index + side
				)
			end
			if zone == "Farm" then
				buildCascade(f, s0 + 150)
				Road.waterfall(f, s0 + 60, 1, 40)
			elseif zone == "Desert" then
				buildPyramid(f, Layout.point(s0 + 150, -125))
			end
		end
	end
	buildVolcano(parent)
end

---------------------------------------------------------------------------

function MapBuilder.isInsidePlot(index: number, position: Vector3): boolean
	local plot = MapBuilder.plots[index]
	if not plot then
		return false
	end
	local localPos = plot.cframe:PointToObjectSpace(position)
	return math.abs(localPos.X) <= Layout.PLOT_SIZE.X / 2 + 1
		and math.abs(localPos.Z) <= Layout.PLOT_SIZE.Z / 2 + 1
		and localPos.Y > -4
		and localPos.Y < 30
end

-- Returns the plot index a position is inside, if any.
function MapBuilder.plotAt(position: Vector3): number?
	for index in MapBuilder.plots do
		if MapBuilder.isInsidePlot(index, position) then
			return index
		end
	end
	return nil
end

function MapBuilder.init(_self: any)
	local existing = Workspace:FindFirstChild("PapaMap")
	if existing then
		existing:Destroy()
	end
	-- Hide the default Baseplate of a fresh place (only if it is the stock one).
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") and baseplate.Size.X >= 512 then
		baseplate:Destroy()
	end
	-- The Baseplate template also ships a SpawnLocation at the origin (on our entrance
	-- road) and its own Bloom / SunRays / DepthOfField, which stack on top of the
	-- map's effects. Players spawn from PapaMap.Home.HubSpawn and the map adds its
	-- own "Map..." effects below; Sky and Atmosphere are kept (the game uses them).
	for _, child in Workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end
	for _, child in Lighting:GetChildren() do
		local templateEffect = child:IsA("BloomEffect")
			or child:IsA("SunRaysEffect")
			or child:IsA("DepthOfFieldEffect")
		if templateEffect and string.sub(child.Name, 1, 3) ~= "Map" then
			child:Destroy()
		end
	end

	local root = folder("PapaMap", Workspace)
	MapBuilder.root = root
	MapBuilder.papaFolder = folder("Papas", root)

	buildHome(root)
	local plotsFolder = folder("Plots", root)
	for i = 1, Layout.PLOT_COUNT do
		MapBuilder.plots[i] = Base.build(plotsFolder, i)
	end
	buildZones(root)

	-- Global atmosphere (per-zone tint is applied client-side by ZoneController)
	-- V1 lighting preset (docs/VISUAL_DEVELOPMENT_PACKAGE.md §7): warm sun, soft long shadows,
	-- full environment light and reflections, gentle exposure lift.
	Lighting.Ambient = Color3.fromRGB(140, 130, 110)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 150)
	Lighting.Brightness = 2.4
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ExposureCompensation = 0.15
	Lighting.GeographicLatitude = 35
	Lighting.ShadowSoftness = 0.2
	local function effect(className: string, props: { [string]: any })
		local old = Lighting:FindFirstChild("Map" .. className)
		if old then
			old:Destroy()
		end
		local e = Instance.new(className)
		e.Name = "Map" .. className
		for key, value in props do
			(e :: any)[key] = value
		end
		e.Parent = Lighting
	end
	effect("BloomEffect", { Intensity = 0.25, Size = 18, Threshold = 2.0 })
	effect("SunRaysEffect", { Intensity = 0.04, Spread = 0.5 })
	effect("ColorCorrectionEffect", { Saturation = 0.12, Contrast = 0.08, Brightness = 0 })
	-- Atmosphere: reuse the place's one (ZoneController tints its Color per zone) or make one.
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		local created = Instance.new("Atmosphere")
		created.Parent = Lighting
		atmosphere = created
	end
	local air = atmosphere :: Atmosphere
	air.Density = 0.3
	air.Offset = 0.25
	air.Haze = 1.4
	air.Glare = 0.35
	air.Color = Color3.fromRGB(199, 215, 235)
	air.Decay = Color3.fromRGB(106, 112, 125)
	-- Dynamic clouds (built into the engine, no asset).
	local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")
	if not clouds then
		local created = Instance.new("Clouds")
		created.Parent = Workspace.Terrain
		clouds = created
	end
	local sky = clouds :: Clouds
	sky.Cover = 0.55
	sky.Density = 0.65
	sky.Color = Color3.fromRGB(255, 250, 245)
end

return MapBuilder
