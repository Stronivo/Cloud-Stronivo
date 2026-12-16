--!strict
-- Builds the whole map from code into Workspace.PapaMap: hub island, speed track,
-- 8 bases, 4 world islands with portals, 3 secret rooms. Other systems read the
-- references exposed here (only after every init() has run).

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

export type PlotRefs = Base.PlotRefs

export type ConveyorRefs = {
	world: string,
	points: { Vector3 },
	folder: Folder,
}

local MapBuilder = {
	root = (nil :: any) :: Folder,
	plots = {} :: { PlotRefs },
	conveyors = {} :: { [string]: ConveyorRefs },
	gates = {} :: { BasePart },
	portals = {} :: { BasePart },
	worldSpawns = {} :: { [string]: CFrame },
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
local BROWN = Color3.fromRGB(58, 34, 22)
local GRASS = Color3.fromRGB(110, 200, 80)
local STONE = Color3.fromRGB(200, 190, 175)

type PartProps = {
	name: string?,
	size: Vector3,
	cframe: CFrame,
	color: Color3?,
	material: Enum.Material?,
	shape: Enum.PartType?,
	transparency: number?,
	collide: boolean?,
	parent: Instance,
}

local function part(props: PartProps): Part
	local p = Instance.new("Part")
	p.Name = props.name or "Part"
	p.Anchored = true
	p.Size = props.size
	p.CFrame = props.cframe
	p.Color = props.color or STONE
	p.Material = props.material or Enum.Material.SmoothPlastic
	if props.shape then
		p.Shape = props.shape
	end
	p.Transparency = props.transparency or 0
	p.CanCollide = if props.collide == nil then true else props.collide
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.parent
	return p
end

local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- Flat disc (cylinder lying down) with its top surface at y = top.
local function disc(
	name: string,
	center: Vector3,
	radius: number,
	top: number,
	thickness: number,
	color: Color3,
	material: Enum.Material,
	parent: Instance
): Part
	return part({
		name = name,
		size = Vector3.new(thickness, radius * 2, radius * 2),
		cframe = CFrame.new(center.X, top - thickness / 2, center.Z)
			* CFrame.Angles(0, 0, math.pi / 2),
		color = color,
		material = material,
		shape = Enum.PartType.Cylinder,
		parent = parent,
	})
end

local function label(
	parent: BasePart,
	text: string,
	face: Enum.NormalId,
	color: Color3?,
	background: Color3?
): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = parent
	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundColor3 = background or CREAM
	textLabel.BackgroundTransparency = if background then 0 else 1
	textLabel.TextColor3 = color or BROWN
	textLabel.Font = Enum.Font.FredokaOne
	textLabel.TextScaled = true
	textLabel.Text = text
	local stroke = Instance.new("UIStroke")
	stroke.Color = BROWN
	stroke.Thickness = 3
	stroke.Parent = textLabel
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.05, 0)
	padding.PaddingRight = UDim.new(0.05, 0)
	padding.Parent = textLabel
	textLabel.Parent = gui
	return textLabel
end

local function sign(
	parent: Instance,
	text: string,
	cframe: CFrame,
	size: Vector2,
	color: Color3
): (Part, TextLabel)
	local board = part({
		name = "Sign",
		size = Vector3.new(size.X, size.Y, 0.6),
		cframe = cframe,
		color = color,
		parent = parent,
	})
	-- Two posts from the board's bottom edge down to the ground below it.
	local boardBottom = cframe.Position.Y - size.Y / 2
	local groundY = boardBottom - 30
	local hit = Workspace:Raycast(cframe.Position, Vector3.new(0, -200, 0))
	if hit then
		groundY = hit.Position.Y
	end
	local postHeight = math.max(boardBottom - groundY, 0.5)
	for side = -1, 1, 2 do
		local anchor = (cframe * CFrame.new(side * (size.X / 2 - 0.6), 0, 0)).Position
		part({
			name = "Post",
			size = Vector3.new(0.6, postHeight, 0.6),
			cframe = CFrame.new(anchor.X, groundY + postHeight / 2, anchor.Z),
			color = BROWN,
			material = Enum.Material.Wood,
			parent = parent,
		})
	end
	local textLabel = label(board, text, Enum.NormalId.Front, BROWN, color)
	label(board, text, Enum.NormalId.Back, BROWN, color)
	return board, textLabel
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

---------------------------------------------------------------------------
-- Hub
---------------------------------------------------------------------------

local function buildConveyor(
	parent: Instance,
	world: string,
	center: Vector3,
	radius: number,
	segments: number
)
	local f = folder("Conveyor_" .. world, parent)
	local points: { Vector3 } = {}
	for i = 0, segments - 1 do
		local angle = i / segments * math.pi * 2
		table.insert(
			points,
			center + Vector3.new(math.cos(angle) * radius, 1.5, math.sin(angle) * radius)
		)
	end
	for i, a in points do
		local b = points[i % #points + 1]
		local mid = (a + b) / 2
		local length = (b - a).Magnitude + 0.6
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
				size = Vector3.new(0.8, 1.6, length),
				cframe = belt.CFrame * CFrame.new(side * 4.9, 0.6, 0),
				color = GOLD,
				material = Enum.Material.Metal,
				parent = f,
			})
		end
	end
	-- Start marker
	local startArch = part({
		name = "StartArch",
		size = Vector3.new(12, 1.5, 1.5),
		cframe = CFrame.new(points[1] + Vector3.new(0, 9, 0)),
		color = KETCHUP,
		parent = f,
	})
	label(startArch, "FRESH PAPAS", Enum.NormalId.Front, CREAM, KETCHUP)
	for side = -1, 1, 2 do
		part({
			name = "ArchLeg",
			size = Vector3.new(1.2, 9, 1.2),
			cframe = CFrame.new(points[1] + Vector3.new(side * 5.5, 3.5, 0)),
			color = KETCHUP,
			parent = f,
		})
	end
	MapBuilder.conveyors[world] = { world = world, points = points, folder = f }
end

local function buildTrack(parent: Instance)
	local f = folder("SpeedTrack", parent)
	local segments = 48
	local radius = (Layout.TRACK_INNER + Layout.TRACK_OUTER) / 2
	local width = Layout.TRACK_OUTER - Layout.TRACK_INNER
	for i = 0, segments - 1 do
		local a0 = i / segments * math.pi * 2
		local a1 = (i + 1) / segments * math.pi * 2
		local p0 = Vector3.new(math.cos(a0) * radius, 0.15, math.sin(a0) * radius)
		local p1 = Vector3.new(math.cos(a1) * radius, 0.15, math.sin(a1) * radius)
		local length = (p1 - p0).Magnitude + 0.5
		part({
			name = "TrackSegment",
			size = Vector3.new(width, 0.3, length),
			cframe = CFrame.lookAt((p0 + p1) / 2, p1),
			color = Color3.fromRGB(200, 60, 45),
			material = Enum.Material.Fabric,
			parent = f,
		})
		if i % 2 == 0 then
			part({
				name = "Lane",
				size = Vector3.new(0.4, 0.32, length * 0.6),
				cframe = CFrame.lookAt((p0 + p1) / 2, p1),
				color = Color3.new(1, 1, 1),
				collide = false,
				parent = f,
			})
		end
	end
	-- Gates (ordered, counter-clockwise as seen from above = increasing angle)
	for g = 1, Layout.TRACK_GATES do
		local angle = (g - 1) / Layout.TRACK_GATES * math.pi * 2 + math.pi / Layout.TRACK_GATES
		local position = Vector3.new(math.cos(angle) * radius, 6, math.sin(angle) * radius)
		local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
		local cf = CFrame.lookAt(position, position + tangent)
		local gate = part({
			name = "Gate" .. g,
			size = Vector3.new(width + 2, 12, 1),
			cframe = cf,
			transparency = 1,
			collide = false,
			parent = f,
		})
		gate.CanQuery = false
		gate:SetAttribute("GateIndex", g)
		for side = -1, 1, 2 do
			part({
				name = "GatePost",
				size = Vector3.new(1, 12, 1),
				cframe = cf * CFrame.new(side * (width / 2 + 1), 0, 0),
				color = if g == 1 then GOLD else Color3.new(1, 1, 1),
				parent = f,
			})
		end
		local top = part({
			name = "GateTop",
			size = Vector3.new(width + 3, 2, 1),
			cframe = cf * CFrame.new(0, 6, 0),
			color = if g == 1 then GOLD else KETCHUP,
			parent = f,
		})
		if g == 1 then
			label(top, "FINISH", Enum.NormalId.Front, BROWN, GOLD)
			label(top, "FINISH", Enum.NormalId.Back, BROWN, GOLD)
		end
		table.insert(MapBuilder.gates, gate)
	end
end

local function buildHub(parent: Instance)
	local hub = folder("Hub", parent)

	-- Floating island: grass top, rocky underside
	disc("Ground", Vector3.zero, Layout.HUB_RADIUS, 0, 6, GRASS, Enum.Material.Grass, hub)
	disc("Plaza", Vector3.zero, 90, 0.1, 1, CREAM, Enum.Material.Pavement, hub)
	for i = 1, 3 do
		local r = Layout.HUB_RADIUS * (1 - i * 0.22)
		disc(
			"Rock" .. i,
			Vector3.new(0, 0, 0),
			r,
			-6 - (i - 1) * 14,
			14,
			Color3.fromRGB(120, 95, 70),
			Enum.Material.Rock,
			hub
		)
	end

	-- Spawn
	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Name = "HubSpawn"
	spawnLocation.Anchored = true
	spawnLocation.Size = Vector3.new(14, 1, 14)
	spawnLocation.CFrame = CFrame.new(Layout.SPAWN - Vector3.new(0, 2.5, 0))
	spawnLocation.Color = GOLD
	spawnLocation.Material = Enum.Material.SmoothPlastic
	spawnLocation.Duration = 0
	spawnLocation.Neutral = true
	spawnLocation.Parent = hub
	MapBuilder.worldSpawns.City = CFrame.new(Layout.SPAWN)

	-- Plaza rings, statue and the title sign
	disc(
		"PlazaRing",
		Vector3.zero,
		70,
		0.2,
		1,
		Color3.fromRGB(205, 200, 190),
		Enum.Material.Pavement,
		hub
	)
	disc(
		"PlazaInner",
		Vector3.zero,
		30,
		0.3,
		1,
		Color3.fromRGB(235, 225, 200),
		Enum.Material.Marble,
		hub
	)
	part({
		name = "Pedestal",
		size = Vector3.new(6, 24, 24),
		cframe = CFrame.new(0, 3, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(240, 235, 225),
		material = Enum.Material.Marble,
		shape = Enum.PartType.Cylinder,
		parent = hub,
	})
	part({
		name = "PedestalTop",
		size = Vector3.new(2, 18, 18),
		cframe = CFrame.new(0, 7, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(110, 200, 255),
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		parent = hub,
	})
	local statueDef = Papas.get(Papas.STATUE)
	if statueDef then
		local statue = PapaModels.build(statueDef, { scale = 4, effects = false })
		statue.Name = "Statue"
		statue:PivotTo(
			CFrame.new(0, 8, 0)
				* CFrame.Angles(0, math.pi, 0)
				* CFrame.new(0, PapaModels.FOOT_OFFSET * statueDef.scale * 4, 0)
		)
		statue.Parent = hub
	end
	local titleBoard = part({
		name = "TitleSign",
		size = Vector3.new(22, 6, 1),
		cframe = CFrame.new(0, 4.5, 13) * CFrame.Angles(math.rad(-10), 0, 0),
		color = Color3.fromRGB(34, 37, 48),
		parent = hub,
	})
	local title = Kit.text(
		titleBoard,
		{ text = "STEAL A PAPA FRITA", face = Enum.NormalId.Back, color = GOLD, stroke = true }
	)
	title.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)

	buildConveyor(hub, "City", Vector3.zero, Layout.CONVEYOR_RADIUS, 28)
	buildTrack(hub)

	-- Landmarks round the plaza (concept-art layout: Space at the top, Shop at the bottom)
	local function landmarkCf(angleDeg: number): CFrame
		local a = math.rad(angleDeg)
		local position = Vector3.new(math.cos(a), 0, math.sin(a)) * Layout.LANDMARK_RADIUS
		return CFrame.lookAt(position, Vector3.zero)
	end
	local landmarks = folder("Landmarks", hub)
	local gates: { { angle: number, id: string } } = {
		{ angle = 180, id = "Desert" },
		{ angle = 225, id = "Volcano" },
		{ angle = 270, id = "Space" },
		{ angle = 315, id = "Frozen" },
	}
	for _, g in gates do
		local def = Worlds.get(g.id)
		if def then
			local field = Landmarks.worldGate(
				landmarks,
				landmarkCf(g.angle),
				g.id,
				string.upper(def.name),
				g.id :: any
			)
			table.insert(MapBuilder.portals, field)
		end
	end
	Landmarks.city(landmarks, landmarkCf(0))
	MapBuilder.boards = Landmarks.leaderboards(landmarks, landmarkCf(45))
	Landmarks.shop(landmarks, landmarkCf(90))
	Landmarks.rebirth(landmarks, landmarkCf(135))

	-- Paths: to every landmark, and along every base bridge to the track
	local paths = folder("Paths", hub)
	local function path(angleDeg: number, fromR: number, toR: number, width: number)
		local a = math.rad(angleDeg)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local mid = dir * (fromR + toR) / 2
		part({
			name = "Path",
			size = Vector3.new(width, 0.4, toR - fromR),
			cframe = CFrame.lookAt(
				mid + Vector3.new(0, 0.2, 0),
				mid + Vector3.new(0, 0.2, 0) + dir
			),
			color = Color3.fromRGB(215, 205, 185),
			material = Enum.Material.Pavement,
			parent = paths,
		})
		local side = Vector3.new(-dir.Z, 0, dir.X)
		local r = fromR + 6
		while r < toR - 2 do
			Landmarks.lamp(paths, dir * r + side * (width / 2 + 1.5))
			Landmarks.lamp(paths, dir * r - side * (width / 2 + 1.5))
			r += 26
		end
	end
	for angle = 0, 315, 45 do
		path(angle, 70, Layout.LANDMARK_RADIUS - 14, 12)
	end
	for i = 0, Layout.PLOT_COUNT - 1 do
		path(22.5 + i * 45, 70, Layout.TRACK_INNER, 10)
	end

	-- Bridges to the plots
	for i = 1, Layout.PLOT_COUNT do
		local plotCf = Layout.plotCFrame(i)
		local startR = Layout.HUB_RADIUS - 4
		-- ends exactly at the base landing: overlapping coplanar floors flicker
		local endR = Layout.PLOT_RADIUS - Layout.PLOT_SIZE.Z / 2 - Layout.PLOT_LANDING
		local dir = plotCf.Position.Unit
		local mid = dir * (startR + endR) / 2
		part({
			name = "Bridge",
			size = Vector3.new(16, 1, endR - startR),
			cframe = CFrame.lookAt(
				mid - Vector3.new(0, 0.5, 0),
				mid - Vector3.new(0, 0.5, 0) + dir
			),
			color = Color3.fromRGB(160, 110, 70),
			material = Enum.Material.WoodPlanks,
			parent = hub,
		})
	end

	-- Scenery: voxel trees between the landmarks, a fence round the island edge,
	-- waterfalls pouring off the cliffs.
	local scenery = folder("Scenery", hub)
	local random = Random.new(7)
	for i = 0, 15 do
		local angle = i * 22.5 + 11.25
		for _, r in { 158, 174 } do
			local a = math.rad(angle + random:NextNumber(-3, 3))
			Landmarks.voxelTree(
				scenery,
				Vector3.new(math.cos(a), 0, math.sin(a)) * (r + random:NextNumber(-3, 3)),
				random:NextNumber(0.9, 1.25)
			)
		end
	end
	-- Flower beds between every landmark path and base path
	for i = 0, 15 do
		local a = math.rad(11.25 + i * 22.5)
		Landmarks.flowerBed(scenery, Vector3.new(math.cos(a), 0, math.sin(a)) * 120, i)
	end
	for i = 0, Layout.PLOT_COUNT - 1 do
		local a0 = math.rad(22.5 + i * 45 + 4)
		local a1 = math.rad(22.5 + (i + 1) * 45 - 4)
		local steps = 4
		for k = 0, steps - 1 do
			local ta = a0 + (a1 - a0) * k / steps
			local tb = a0 + (a1 - a0) * (k + 1) / steps
			local r = Layout.HUB_RADIUS - 2
			Landmarks.fence(
				scenery,
				Vector3.new(math.cos(ta), 0, math.sin(ta)) * r,
				Vector3.new(math.cos(tb), 0, math.sin(tb)) * r
			)
		end
	end
	for _, angle in { 10, 100, 190, 280 } do
		local a = math.rad(angle)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local fall = part({
			name = "Waterfall",
			size = Vector3.new(10, 60, 1),
			cframe = CFrame.lookAt(
				dir * (Layout.HUB_RADIUS + 1) - Vector3.new(0, 30, 0),
				Vector3.new(0, -30, 0)
			),
			color = Color3.fromRGB(110, 190, 255),
			material = Enum.Material.Glass,
			transparency = 0.25,
			collide = false,
			parent = scenery,
		})
		fall.CanQuery = false
		part({
			name = "Stream",
			size = Vector3.new(10, 0.3, 22),
			cframe = CFrame.lookAt(
				dir * (Layout.HUB_RADIUS - 10) + Vector3.new(0, 0.1, 0),
				dir * Layout.HUB_RADIUS + Vector3.new(0, 0.1, 0)
			),
			color = Color3.fromRGB(110, 190, 255),
			material = Enum.Material.Glass,
			transparency = 0.2,
			collide = false,
			parent = scenery,
		})
		local mist = Instance.new("ParticleEmitter")
		mist.Color = ColorSequence.new(Color3.fromRGB(220, 240, 255))
		mist.Rate = 20
		mist.Speed = NumberRange.new(3, 6)
		mist.Lifetime = NumberRange.new(1, 2)
		mist.Size = NumberSequence.new(2, 0)
		mist.Transparency = NumberSequence.new(0.4, 1)
		mist.EmissionDirection = Enum.NormalId.Bottom
		mist.Parent = fall
	end

	-- Secret 1: room behind the waterfall (west rock wall inside the hub)
	local secret = folder("Cascada", hub)
	local caveAngle = math.rad(240)
	local cavePos = Vector3.new(math.cos(caveAngle), 0, math.sin(caveAngle)) * 168
	local wallCf = CFrame.lookAt(cavePos, Vector3.zero)
	part({
		name = "Cliff",
		size = Vector3.new(30, 26, 16),
		cframe = wallCf * CFrame.new(0, 13, 6),
		color = Color3.fromRGB(130, 120, 110),
		material = Enum.Material.Slate,
		parent = secret,
	})
	-- Hollow room inside the cliff (walls only; the cliff block above is replaced by a shell)
	local cliff = secret:FindFirstChild("Cliff") :: Part
	cliff:Destroy()
	for _, spec in
		{
			{ Vector3.new(30, 26, 2), Vector3.new(0, 13, 13) }, -- back
			{ Vector3.new(2, 26, 16), Vector3.new(-14, 13, 6) }, -- left
			{ Vector3.new(2, 26, 16), Vector3.new(14, 13, 6) }, -- right
			{ Vector3.new(30, 2, 16), Vector3.new(0, 25, 6) }, -- roof
			{ Vector3.new(9, 26, 2), Vector3.new(-10.5, 13, -1) }, -- front left
			{ Vector3.new(9, 26, 2), Vector3.new(10.5, 13, -1) }, -- front right
			{ Vector3.new(12, 14, 2), Vector3.new(0, 19, -1) }, -- front lintel
		}
	do
		part({
			name = "CliffWall",
			size = spec[1],
			cframe = wallCf * CFrame.new(spec[2]),
			color = Color3.fromRGB(130, 120, 110),
			material = Enum.Material.Slate,
			parent = secret,
		})
	end
	part({
		name = "Waterfall",
		size = Vector3.new(12, 24, 1),
		cframe = wallCf * CFrame.new(0, 12, -2.5),
		color = Color3.fromRGB(90, 170, 255),
		material = Enum.Material.Glass,
		transparency = 0.35,
		collide = false,
		parent = secret,
	}).CanQuery =
		false
	local splash = Instance.new("ParticleEmitter")
	splash.Color = ColorSequence.new(Color3.fromRGB(200, 230, 255))
	splash.Rate = 30
	splash.Speed = NumberRange.new(2, 5)
	splash.Lifetime = NumberRange.new(0.6, 1)
	splash.Size = NumberSequence.new(1.2, 0)
	splash.Transparency = NumberSequence.new(0.3, 1)
	splash.Parent = secret:FindFirstChild("Waterfall") :: Instance
	local papoi = part({
		name = "PapoiButton",
		size = Vector3.new(1, 3, 3),
		cframe = wallCf * CFrame.new(0, 2, 11) * CFrame.Angles(0, 0, math.pi / 2),
		color = KETCHUP,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		parent = secret,
	})
	addPrompt(papoi, "Press?", "Mystery button", 0, 8)
	MapBuilder.papoiButton = papoi
	table.insert(MapBuilder.secretSpots, wallCf * CFrame.new(0, 3, 7))
end

---------------------------------------------------------------------------
-- Worlds
---------------------------------------------------------------------------

local WORLD_STYLE = {
	Desert = {
		ground = Color3.fromRGB(240, 205, 130),
		material = Enum.Material.Sand,
		rock = Color3.fromRGB(200, 150, 90),
	},
	Frozen = {
		ground = Color3.fromRGB(235, 245, 255),
		material = Enum.Material.Snow,
		rock = Color3.fromRGB(150, 190, 230),
	},
	Volcano = {
		ground = Color3.fromRGB(70, 45, 40),
		material = Enum.Material.Basalt,
		rock = Color3.fromRGB(50, 30, 25),
	},
	Space = {
		ground = Color3.fromRGB(70, 60, 110),
		material = Enum.Material.Slate,
		rock = Color3.fromRGB(40, 35, 70),
	},
}

local function rng(seed: number): Random
	return Random.new(seed)
end

local function buildDesert(f: Folder, center: Vector3)
	local random = rng(11)
	-- Pyramid with a hidden entrance (secret 2: room below the floor)
	local pyramidCenter = center + Vector3.new(70, 0, -40)
	for level = 0, 5 do
		local s = 44 - level * 8
		part({
			name = "PyramidStep",
			size = Vector3.new(s, 4, s),
			cframe = CFrame.new(pyramidCenter + Vector3.new(0, 2 + level * 4, 0)),
			color = Color3.fromRGB(225, 185, 110),
			material = Enum.Material.Sandstone,
			parent = f,
		})
	end
	-- Fake brick: walk through it into a shaft
	local fake = part({
		name = "LooseBrick",
		size = Vector3.new(6, 6, 2),
		cframe = CFrame.new(pyramidCenter + Vector3.new(0, 3, -22.5)),
		color = Color3.fromRGB(215, 175, 100),
		material = Enum.Material.Sandstone,
		collide = false,
		parent = f,
	})
	fake.CanQuery = false
	-- carve: we cannot CSG at runtime cheaply, so the secret room is under the island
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
	-- Teleport pad behind the loose brick drops you into the room
	local drop = part({
		name = "SecretDrop",
		size = Vector3.new(6, 6, 4),
		cframe = CFrame.new(pyramidCenter + Vector3.new(0, 3, -19)),
		transparency = 1,
		collide = false,
		parent = f,
	})
	drop:SetAttribute("TeleportTo", roomCenter + Vector3.new(0, 3, 0))
	local exitPad = part({
		name = "SecretExit",
		size = Vector3.new(4, 0.4, 4),
		cframe = CFrame.new(roomCenter + Vector3.new(8, 0.2, 8)),
		color = GOLD,
		material = Enum.Material.Neon,
		parent = f,
	})
	exitPad:SetAttribute("TeleportTo", pyramidCenter + Vector3.new(0, 3, -32))
	-- Ultimate Papa spot in the corner opposite the Forgotten Papa: both prompts use E and the nearer
	-- one wins, so they must not share the spot where the drop lands you.
	table.insert(MapBuilder.secretSpots, CFrame.new(roomCenter + Vector3.new(7, 3, -7)))
	MapBuilder.fantasmaSpot = CFrame.new(roomCenter + Vector3.new(-6, 3, -6))

	for _ = 1, 12 do
		local angle = random:NextNumber(0, math.pi * 2)
		local r = random:NextNumber(70, 120)
		local p = center + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
		if (p - pyramidCenter).Magnitude > 40 then
			local h = random:NextNumber(6, 12)
			part({
				name = "Cactus",
				size = Vector3.new(2.4, h, 2.4),
				cframe = CFrame.new(p + Vector3.new(0, h / 2, 0)),
				color = Color3.fromRGB(80, 160, 70),
				material = Enum.Material.Grass,
				parent = f,
			})
			part({
				name = "CactusArm",
				size = Vector3.new(4, 1.6, 1.6),
				cframe = CFrame.new(p + Vector3.new(1.6, h * 0.6, 0)),
				color = Color3.fromRGB(80, 160, 70),
				material = Enum.Material.Grass,
				parent = f,
			})
		end
	end
end

local function buildFrozen(f: Folder, center: Vector3)
	local random = rng(22)
	for _ = 1, 16 do
		local angle = random:NextNumber(0, math.pi * 2)
		local r = random:NextNumber(70, 120)
		local p = center + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
		local h = random:NextNumber(8, 20)
		local spike = part({
			name = "IceSpike",
			size = Vector3.new(4, h, 4),
			cframe = CFrame.new(p + Vector3.new(0, h / 2, 0)) * CFrame.Angles(
				random:NextNumber(-0.2, 0.2),
				random:NextNumber(0, 6),
				random:NextNumber(-0.2, 0.2)
			),
			color = Color3.fromRGB(170, 220, 255),
			material = Enum.Material.Ice,
			parent = f,
		})
		spike.Transparency = 0.2
	end
	-- Snowmen
	for i = 1, 3 do
		local p = center + Vector3.new(-80 + i * 20, 0, 70)
		for j, size in { 6, 4.5, 3 } do
			part({
				name = "Snowman",
				size = Vector3.new(size, size, size),
				cframe = CFrame.new(p + Vector3.new(0, ({ 3, 7.5, 11 })[j], 0)),
				color = Color3.new(1, 1, 1),
				material = Enum.Material.Snow,
				shape = Enum.PartType.Ball,
				parent = f,
			})
		end
	end
end

local function buildVolcano(f: Folder, center: Vector3)
	-- Volcano cone made of stacked cylinders, crater at the top (secret 3)
	local volcanoCenter = center + Vector3.new(-60, 0, 60)
	for level = 0, 7 do
		local r = 40 - level * 4.2
		local ring = part({
			name = "VolcanoRing",
			size = Vector3.new(5, r * 2, r * 2),
			cframe = CFrame.new(volcanoCenter + Vector3.new(0, 2.5 + level * 5, 0))
				* CFrame.Angles(0, 0, math.pi / 2),
			color = Color3.fromRGB(60, 35, 30),
			material = Enum.Material.Basalt,
			shape = Enum.PartType.Cylinder,
			parent = f,
		})
		local _ = ring
	end
	local craterTop = volcanoCenter + Vector3.new(0, 40, 0)
	local lava = part({
		name = "Lava",
		size = Vector3.new(1, 14, 14),
		cframe = CFrame.new(craterTop + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(255, 100, 20),
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		parent = f,
	})
	local fire = Instance.new("Fire")
	fire.Size = 10
	fire.Heat = 15
	fire.Parent = lava
	-- Stairs spiralling up the volcano
	for i = 0, 19 do
		local angle = i * 0.42
		local r = 42 - i * 1.6
		part({
			name = "Stair",
			size = Vector3.new(8, 1, 6),
			cframe = CFrame.new(
				volcanoCenter + Vector3.new(math.cos(angle) * r, 1 + i * 2, math.sin(angle) * r)
			) * CFrame.Angles(0, -angle, 0),
			color = Color3.fromRGB(90, 60, 50),
			material = Enum.Material.Basalt,
			parent = f,
		})
	end
	table.insert(MapBuilder.secretSpots, CFrame.new(craterTop + Vector3.new(4, 3, 0)))
	-- Lava rivers (decor, non-lethal)
	for i = 1, 3 do
		part({
			name = "LavaRiver",
			size = Vector3.new(6, 0.3, 80),
			cframe = CFrame.new(center + Vector3.new(40 + i * 12, 0.15, -20))
				* CFrame.Angles(0, i * 0.3, 0),
			color = Color3.fromRGB(255, 90, 20),
			material = Enum.Material.Neon,
			collide = false,
			parent = f,
		})
	end
end

local function buildSpace(f: Folder, center: Vector3)
	local random = rng(44)
	for _ = 1, 14 do
		local p = center
			+ Vector3.new(
				random:NextNumber(-200, 200),
				random:NextNumber(20, 120),
				random:NextNumber(-200, 200)
			)
		if Vector3.new(p.X - center.X, 0, p.Z - center.Z).Magnitude > 140 then
			local s = random:NextNumber(6, 22)
			part({
				name = "Asteroid",
				size = Vector3.new(s, s * 0.8, s),
				cframe = CFrame.new(p)
					* CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0),
				color = Color3.fromRGB(90, 85, 110),
				material = Enum.Material.Slate,
				parent = f,
			})
		end
	end
	local planet = part({
		name = "Planet",
		size = Vector3.new(80, 80, 80),
		cframe = CFrame.new(center + Vector3.new(-220, 140, -260)),
		color = Color3.fromRGB(255, 150, 60),
		shape = Enum.PartType.Ball,
		collide = false,
		parent = f,
	})
	planet.Material = Enum.Material.Sand
	part({
		name = "PlanetRing",
		size = Vector3.new(2, 140, 140),
		cframe = planet.CFrame * CFrame.Angles(0.4, 0, math.pi / 2 + 0.3),
		color = Color3.fromRGB(255, 220, 160),
		shape = Enum.PartType.Cylinder,
		collide = false,
		transparency = 0.4,
		parent = f,
	})
	-- Rocket launch pad
	local padCenter = center + Vector3.new(60, 0, 50)
	part({
		name = "LaunchPad",
		size = Vector3.new(2, 30, 30),
		cframe = CFrame.new(padCenter + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(80, 80, 90),
		material = Enum.Material.DiamondPlate,
		shape = Enum.PartType.Cylinder,
		parent = f,
	})
	part({
		name = "Rocket",
		size = Vector3.new(8, 36, 8),
		cframe = CFrame.new(padCenter + Vector3.new(0, 20, 0)),
		color = Color3.new(1, 1, 1),
		parent = f,
	})
	part({
		name = "RocketTip",
		size = Vector3.new(8, 8, 8),
		cframe = CFrame.new(padCenter + Vector3.new(0, 38, 0)),
		color = KETCHUP,
		shape = Enum.PartType.Ball,
		parent = f,
	})
end

local function buildWorlds(parent: Instance)
	for _, def in Worlds.LIST do
		if def.id ~= "City" then
			local f = folder("World_" .. def.id, parent)
			local center = Layout.WORLD_CENTERS[def.id]
			local style = WORLD_STYLE[def.id]
			disc(
				"Ground",
				center,
				Layout.WORLD_RADIUS,
				center.Y,
				6,
				style.ground,
				style.material,
				f
			)
			for i = 1, 3 do
				disc(
					"Rock" .. i,
					center,
					Layout.WORLD_RADIUS * (1 - i * 0.22),
					center.Y - 6 - (i - 1) * 12,
					12,
					style.rock,
					Enum.Material.Rock,
					f
				)
			end
			buildConveyor(f, def.id, center, 45, 24)
			local spawnCf = CFrame.new(center + Vector3.new(0, 3, 95))
			MapBuilder.worldSpawns[def.id] = spawnCf
			local returnCf = CFrame.lookAt(center + Vector3.new(0, 0, 118), center)
			table.insert(MapBuilder.portals, Landmarks.returnGate(f, returnCf, def.id :: any))
			local _, title = sign(
				f,
				def.name,
				CFrame.lookAt(center + Vector3.new(0, 10, 70), center + Vector3.new(0, 10, 200)),
				Vector2.new(30, 6),
				def.color
			)
			title.Name = "WorldTitle"
			-- themed props scattered round the island (not on the arrival side)
			for i = 0, 17 do
				local a = math.rad(120 + i * 17 + (i % 3) * 4)
				local r = 62 + (i % 4) * 15
				Landmarks.worldProp(
					f,
					center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r),
					def.id,
					i + 1
				)
			end
			if def.id == "Desert" then
				buildDesert(f, center)
			elseif def.id == "Frozen" then
				buildFrozen(f, center)
			elseif def.id == "Volcano" then
				buildVolcano(f, center)
			elseif def.id == "Space" then
				buildSpace(f, center)
			end
		end
	end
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

	local root = folder("PapaMap", Workspace)
	MapBuilder.root = root
	MapBuilder.papaFolder = folder("Papas", root)

	buildHub(root)
	local plotsFolder = folder("Plots", root)
	for i = 1, Layout.PLOT_COUNT do
		MapBuilder.plots[i] = Base.build(plotsFolder, i)
	end
	buildWorlds(root)

	-- Global atmosphere (per-world tint is applied client-side)
	Lighting.Ambient = Color3.fromRGB(140, 130, 110)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 150)
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.25
		atmosphere.Haze = 1
		atmosphere.Color = Color3.fromRGB(200, 225, 255)
		atmosphere.Parent = Lighting
	end
end

return MapBuilder
