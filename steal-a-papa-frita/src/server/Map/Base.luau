--!strict
-- A player base: a little house with a fenced yard beside the road.
--
-- Local frame (from Layout.plotCFrame): -Z faces the road and holds the gate.
-- The whole plot (PLOT_SIZE) is the yard, so MapBuilder.isInsidePlot covers it.
--   back       : the house (decor, coloured per plot) with a porch
--   middle     : two rows of 10 glowing pedestals (slots 1-10 back, 11-20 front;
--                upgrades unlock the front row)
--   front left : treadmill under an awning
--   front right: collect pad, upgrade kiosk
--   gate       : arch with the name sign and crown, two gate leaves (close when
--                locked), lock panel just inside; the lock also raises a laser
--                wall all round the fence
-- Ground top is y = 0 everywhere so players walk in from the road without steps.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Layout"))
local Kit = require(script.Parent.Kit)
local Landmarks = require(script.Parent.Landmarks)

local P = Kit.Palette

export type PlotRefs = {
	index: number,
	model: Model,
	cframe: CFrame,
	floor: BasePart,
	slots: { BasePart },
	collect: BasePart,
	lasers: { BasePart }, -- laser walls round the yard, shown while locked
	lockButton: BasePart,
	upgradeStation: BasePart,
	signLabel: TextLabel,
	accents: { BasePart }, -- recoloured with the owner's base colour
	spawn: CFrame,
	-- Training corner (wired up by SpeedService)
	treadmill: BasePart, -- the belt
	trainingZone: BasePart, -- invisible volume above the belt
	speedScreen: BasePart, -- console screen in front of the runner
	doors: { BasePart }, -- gate leaves (open position)
}

local Base = {}

local GATE_WIDTH = 14
local FENCE_HEIGHT = 4
local LASER_HEIGHT = 16
local SLOT_COUNT = 20
local ROW_LENGTH = 10
local PEDESTAL_SPACING = 9

-- House colours (walls, roof), one per plot, like the concept art.
local HOUSES: { { wall: Color3, roof: Color3 } } = {
	{ wall = Color3.fromRGB(150, 95, 220), roof = Color3.fromRGB(95, 55, 160) },
	{ wall = Color3.fromRGB(210, 70, 60), roof = Color3.fromRGB(140, 40, 35) },
	{ wall = Color3.fromRGB(75, 130, 215), roof = Color3.fromRGB(45, 80, 150) },
	{ wall = Color3.fromRGB(70, 75, 100), roof = Color3.fromRGB(40, 42, 60) },
	{ wall = Color3.fromRGB(165, 115, 70), roof = Color3.fromRGB(105, 70, 45) },
	{ wall = Color3.fromRGB(85, 165, 100), roof = Color3.fromRGB(50, 110, 65) },
	{ wall = Color3.fromRGB(240, 150, 60), roof = Color3.fromRGB(170, 90, 40) },
	{ wall = Color3.fromRGB(235, 120, 175), roof = Color3.fromRGB(165, 70, 120) },
}

local WOOD = Color3.fromRGB(150, 100, 60)
local WHITE_WOOD = Color3.fromRGB(245, 238, 225)

function Base.build(parent: Instance, index: number): PlotRefs
	local cf = Layout.plotCFrame(index)
	local size = Layout.PLOT_SIZE
	local halfX, halfZ = size.X / 2, size.Z / 2
	local colors = HOUSES[(index - 1) % #HOUSES + 1]

	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y, z)
	end

	local model = Kit.model("Plot" .. index, parent)
	model:SetAttribute("PlotIndex", index)
	local accents: { BasePart } = {}

	local function accent(
		name: string,
		s: Vector3,
		c: CFrame,
		container: Instance,
		shape: Enum.PartType?,
		material: Enum.Material?
	): Part
		local a = Kit.part({
			name = "Accent",
			size = s,
			cframe = c,
			color = P.Accent,
			-- takes the owner's base colour; Neon by default, Metal for large/low trims
			material = material or Enum.Material.Neon,
			shape = shape,
			castShadow = false,
			parent = container,
		})
		a:SetAttribute("Role", name)
		table.insert(accents, a)
		return a
	end

	local function box(
		name: string,
		s: Vector3,
		c: CFrame,
		color: Color3,
		material: Enum.Material?,
		container: Instance
	): Part
		return Kit.part({
			name = name,
			size = s,
			cframe = c,
			color = color,
			material = material or Enum.Material.SmoothPlastic,
			parent = container,
		})
	end

	-----------------------------------------------------------------------
	-- Yard ground and paths
	local yard = Kit.folder("Yard", model)
	local floor = Kit.part({
		name = "Floor",
		size = Vector3.new(size.X, 2, size.Z),
		cframe = at(0, -1, 0),
		color = Color3.fromRGB(105, 195, 80),
		material = Enum.Material.Grass,
		parent = yard,
	})
	model.PrimaryPart = floor
	-- stone path from the gate to the pedestals (top at 0.1, above the grass)
	box(
		"Path",
		Vector3.new(10, 0.2, 22),
		at(0, 0, -halfZ + 11),
		Color3.fromRGB(215, 205, 185),
		Enum.Material.Cobblestone,
		yard
	)
	-- garden beds along the side fences
	for side = -1, 1, 2 do
		box(
			"GardenBed",
			Vector3.new(3, 0.6, size.Z - 30),
			at(side * (halfX - 2.5), 0.3, 6),
			Color3.fromRGB(110, 75, 50),
			Enum.Material.Ground,
			yard
		)
		for k = 0, 6 do
			Kit.part({
				name = "Flower",
				size = Vector3.new(1.4, 1.4, 1.4),
				cframe = at(side * (halfX - 2.5), 1.1, -10 + k * 6),
				color = if k % 2 == 0
					then Color3.fromRGB(255, 120, 160)
					else Color3.fromRGB(255, 220, 80),
				shape = Enum.PartType.Ball,
				parent = yard,
			})
		end
	end

	-----------------------------------------------------------------------
	-- Fence with a gate in the middle of the front side
	local fence = Kit.folder("Fence", model)
	local gateHalf = GATE_WIDTH / 2
	local function fenceRun(from: Vector3, to: Vector3)
		local length = (to - from).Magnitude
		if length < 0.5 then
			return
		end
		local look = cf * CFrame.lookAt((from + to) / 2, to)
		box(
			"Planks",
			Vector3.new(0.4, FENCE_HEIGHT - 1, length),
			look * CFrame.new(0, (FENCE_HEIGHT - 1) / 2, 0),
			WHITE_WOOD,
			Enum.Material.WoodPlanks,
			fence
		)
		box(
			"Rail",
			Vector3.new(0.6, 0.4, length),
			look * CFrame.new(0, FENCE_HEIGHT - 0.6, 0),
			WOOD,
			Enum.Material.Wood,
			fence
		)
		local posts = math.max(math.floor(length / 8), 1)
		for i = 0, posts do
			local p = from:Lerp(to, i / posts)
			box(
				"FencePost",
				Vector3.new(0.9, FENCE_HEIGHT + 0.4, 0.9),
				at(p.X, (FENCE_HEIGHT + 0.4) / 2, p.Z),
				WOOD,
				Enum.Material.Wood,
				fence
			)
		end
	end
	local x0, x1 = -halfX + 0.3, halfX - 0.3
	local z0, z1 = -halfZ + 0.3, halfZ - 0.3
	fenceRun(Vector3.new(x0, 0, z1), Vector3.new(x1, 0, z1))
	fenceRun(Vector3.new(x0, 0, z0), Vector3.new(x0, 0, z1))
	fenceRun(Vector3.new(x1, 0, z0), Vector3.new(x1, 0, z1))
	fenceRun(Vector3.new(x0, 0, z0), Vector3.new(-gateHalf - 1, 0, z0))
	fenceRun(Vector3.new(gateHalf + 1, 0, z0), Vector3.new(x1, 0, z0))
	-- glowing lamp posts on the corners
	for _, corner in
		{
			Vector3.new(x0, 0, z0),
			Vector3.new(x1, 0, z0),
			Vector3.new(x0, 0, z1),
			Vector3.new(x1, 0, z1),
		}
	do
		box(
			"CornerPost",
			Vector3.new(1.6, 6, 1.6),
			at(corner.X, 3, corner.Z),
			WOOD,
			Enum.Material.Wood,
			fence
		)
		accent("CornerLight", Vector3.new(1.4, 1.4, 1.4), at(corner.X, 6.7, corner.Z), fence)
	end

	-- Laser walls round the yard (PlotService shows them while locked)
	local lasers: { BasePart } = {}
	local function laserWall(s: Vector3, c: CFrame)
		local wall = Kit.part({
			name = "Laser",
			size = s,
			cframe = c,
			color = P.Red,
			material = Enum.Material.Neon,
			transparency = 1,
			collide = false,
			query = false,
			touch = true,
			castShadow = false,
			parent = fence,
		})
		table.insert(lasers, wall)
	end
	laserWall(Vector3.new(size.X, LASER_HEIGHT, 0.4), at(0, LASER_HEIGHT / 2, z0))
	laserWall(Vector3.new(size.X, LASER_HEIGHT, 0.4), at(0, LASER_HEIGHT / 2, z1))
	laserWall(Vector3.new(0.4, LASER_HEIGHT, size.Z), at(x0, LASER_HEIGHT / 2, 0))
	laserWall(Vector3.new(0.4, LASER_HEIGHT, size.Z), at(x1, LASER_HEIGHT / 2, 0))

	-----------------------------------------------------------------------
	-- Gate: arch with the name sign, gate leaves, landing outside
	local entrance = Kit.folder("Entrance", model)
	local archH = 12
	for side = -1, 1, 2 do
		box(
			"GatePost",
			Vector3.new(2, archH, 2),
			at(side * (gateHalf + 1), archH / 2, z0),
			WOOD,
			Enum.Material.Wood,
			entrance
		)
		accent(
			"GateLight",
			Vector3.new(1.2, 1.2, 1.2),
			at(side * (gateHalf + 1), archH + 0.6, z0),
			entrance
		)
	end
	box(
		"GateBeam",
		Vector3.new(GATE_WIDTH + 4, 1.2, 1.6),
		at(0, archH - 0.6, z0),
		WOOD,
		Enum.Material.Wood,
		entrance
	)
	-- Gate leaves, parked open against the fence inside the yard
	local doors: { BasePart } = {}
	for side = -1, 1, 2 do
		local leaf = Kit.part({
			name = "Door",
			size = Vector3.new(gateHalf, FENCE_HEIGHT - 0.6, 0.4),
			cframe = at(
				side * (gateHalf + 1 + gateHalf / 2),
				(FENCE_HEIGHT - 0.6) / 2 + 0.2,
				z0 + 1
			),
			color = WHITE_WOOD,
			material = Enum.Material.WoodPlanks,
			collide = false, -- visual only: the laser wall stops intruders
			parent = entrance,
		})
		leaf:SetAttribute("OpenCFrame", leaf.CFrame)
		leaf:SetAttribute(
			"ClosedCFrame",
			at(side * gateHalf / 2, (FENCE_HEIGHT - 0.6) / 2 + 0.2, z0)
		)
		table.insert(doors, leaf)
	end
	-- Name sign above the gate, with a crown
	local signPart = Kit.part({
		name = "NameSign",
		size = Vector3.new(24, 4, 0.8),
		cframe = at(0, archH + 2, z0),
		color = P.Ink,
		parent = entrance,
	})
	local signLabel = Kit.text(
		signPart,
		{ text = "AVAILABLE", color = Color3.fromRGB(235, 245, 255), stroke = true }
	)
	signLabel.FontFace =
		Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
	signLabel.Name = "FrontLabel"
	accent("SignTrim", Vector3.new(24.6, 0.4, 1), at(0, archH, z0), entrance)
	accent("SignTrim", Vector3.new(24.6, 0.4, 1), at(0, archH + 4, z0), entrance)
	local crownCf = at(0, archH + 5, z0)
	Kit.cylinder("CrownBand", crownCf, 3.6, 1, P.Accent, Enum.Material.Metal, entrance)
	for i = -1, 1 do
		Kit.part({
			name = "CrownSpike",
			size = Vector3.new(0.7, 1.4, 0.7),
			cframe = crownCf * CFrame.new(i * 1.1, 1, 0) * CFrame.Angles(0, math.rad(45), 0),
			color = P.Accent,
			material = Enum.Material.Metal,
			parent = entrance,
		})
	end
	-- Stone landing between the road and the gate
	box(
		"Landing",
		Vector3.new(GATE_WIDTH + 8, 1, Layout.PLOT_LANDING),
		at(0, -0.4, -halfZ - Layout.PLOT_LANDING / 2),
		P.StoneDark,
		Enum.Material.Cobblestone,
		entrance
	)
	for side = -1, 1, 2 do
		Landmarks.lamp(
			entrance,
			(cf * CFrame.new(side * (gateHalf + 5), 0, -halfZ - 4)).Position,
			false
		)
	end
	-- Lock panel just inside, right of the gate
	local lockButton = box(
		"LockButton",
		Vector3.new(3, 5, 1.2),
		at(gateHalf + 5, 2.5, z0 + 3),
		P.Frame,
		Enum.Material.Metal,
		entrance
	)
	local lockFace = Kit.part({
		name = "LockFace",
		size = Vector3.new(2.4, 2.4, 0.2),
		cframe = at(gateHalf + 5, 3.2, z0 + 3 + 0.65) * CFrame.Angles(0, math.pi, 0), -- faces the yard
		color = P.Red,
		material = Enum.Material.Neon,
		collide = false,
		parent = entrance,
	})
	Kit.text(lockFace, { text = "LOCK", color = P.Cream, face = Enum.NormalId.Front })

	-----------------------------------------------------------------------
	-- House at the back
	local house = Kit.folder("House", model)
	local hw, hd, hh = 40, 20, 12
	local hz = halfZ - hd / 2 - 3
	box(
		"HouseWalls",
		Vector3.new(hw, hh, hd),
		at(0, hh / 2, hz),
		colors.wall,
		Enum.Material.Plaster,
		house
	)
	box(
		"Foundation",
		Vector3.new(hw + 1, 1, hd + 1),
		at(0, 0.5, hz),
		P.StoneDark,
		Enum.Material.Cobblestone,
		house
	)
	for side = -1, 1, 2 do
		Kit.wedge({
			name = "Roof",
			size = Vector3.new(hw + 3, 8, hd / 2 + 1.5),
			cframe = at(0, hh + 4, hz + side * (hd / 4 + 0.75))
				* CFrame.Angles(0, if side < 0 then 0 else math.pi, 0),
			color = colors.roof,
			material = Enum.Material.Slate,
			parent = house,
		})
	end
	accent("RoofTrim", Vector3.new(hw + 3.2, 0.5, 0.5), at(0, hh + 8, hz), house)
	accent("EaveTrim", Vector3.new(hw + 3.2, 0.4, 0.4), at(0, hh + 0.2, hz - hd / 2 - 1.3), house)
	box(
		"Chimney",
		Vector3.new(3, 8, 3),
		at(hw / 2 - 7, hh + 6, hz + 3),
		Color3.fromRGB(150, 80, 60),
		Enum.Material.Brick,
		house
	)
	-- door, windows (warm glow) and a porch roof
	local front = hz - hd / 2 - 0.1
	box(
		"HouseDoor",
		Vector3.new(6, 9, 0.4),
		at(0, 4.5 + 1, front),
		Color3.fromRGB(110, 70, 40),
		Enum.Material.WoodPlanks,
		house
	)
	box(
		"DoorKnob",
		Vector3.new(0.6, 0.6, 0.6),
		at(2, 5.5, front - 0.4),
		P.Accent,
		Enum.Material.Metal,
		house
	)
	for side = -1, 1, 2 do
		for _, wx in { 9, 15 } do
			Kit.part({
				name = "Window",
				size = Vector3.new(4, 4, 0.3),
				cframe = at(side * wx, 7, front),
				color = Color3.fromRGB(255, 226, 170),
				material = Enum.Material.Glass,
				castShadow = false,
				parent = house,
			})
			box(
				"WindowFrame",
				Vector3.new(4.8, 0.5, 0.5),
				at(side * wx, 4.8, front - 0.2),
				WHITE_WOOD,
				nil,
				house
			)
		end
	end
	box(
		"Porch",
		Vector3.new(16, 0.6, 6),
		at(0, 0.3, front - 3),
		WOOD,
		Enum.Material.WoodPlanks,
		house
	)
	box(
		"PorchRoof",
		Vector3.new(14, 0.6, 6),
		at(0, 10.5, front - 3),
		colors.roof,
		Enum.Material.Slate,
		house
	)
	for side = -1, 1, 2 do
		box(
			"PorchPost",
			Vector3.new(0.8, 10, 0.8),
			at(side * 6.5, 5.5, front - 5.6),
			WHITE_WOOD,
			Enum.Material.Wood,
			house
		)
	end

	-----------------------------------------------------------------------
	-- Pedestals: two rows of 10 across the yard, in front of the house
	local hall = Kit.folder("DisplayHall", model)
	local slotsFolder = Kit.folder("Slots", model)
	local slots: { BasePart } = {}
	local rows = {
		{ z = 2, top = 1.6 }, -- back row (slots 1-10)
		{ z = -9, top = 0.8 }, -- front row (slots 11-20)
	}
	for i = 1, SLOT_COUNT do
		local row = rows[(i - 1) // ROW_LENGTH + 1]
		local column = (i - 1) % ROW_LENGTH
		local x = (column - (ROW_LENGTH - 1) / 2) * PEDESTAL_SPACING
		local pedestalTop = row.top + 0.4
		Kit.cylinder(
			"Pedestal",
			at(x, row.top / 2 + 0.2, row.z),
			6.2,
			row.top + 0.4,
			Color3.fromRGB(235, 225, 205),
			Enum.Material.Marble,
			hall
		)
		accent(
			"PedestalGlow",
			Vector3.new(0.3, 6.8, 6.8),
			at(x, 0.15, row.z) * CFrame.Angles(0, 0, math.pi / 2),
			hall,
			Enum.PartType.Cylinder,
			Enum.Material.Metal -- the occupied slot top glows in the rarity colour instead
		)
		local slot = Kit.cylinder(
			"Slot" .. i,
			at(x, pedestalTop + 0.15, row.z),
			5.4,
			0.3,
			P.Cream,
			Enum.Material.Marble,
			slotsFolder
		)
		slot:SetAttribute("SlotIndex", i)
		table.insert(slots, slot)
	end

	-----------------------------------------------------------------------
	-- Training corner (front left): treadmill under an awning
	local training = Kit.folder("TrainingRoom", model)
	local tmX, tmZ = -30, -24
	local beltLength = 16
	box(
		"RubberFloor",
		Vector3.new(16, 0.1, 20),
		at(tmX, 0.05, tmZ),
		Color3.fromRGB(96, 101, 114),
		Enum.Material.Rubber,
		training
	).CanCollide =
		false
	for side = -1, 1, 2 do
		box(
			"AwningPost",
			Vector3.new(0.8, 10, 0.8),
			at(tmX + side * 7, 5, tmZ + 9),
			P.Frame,
			Enum.Material.Metal,
			training
		)
		box(
			"AwningPost",
			Vector3.new(0.8, 10, 0.8),
			at(tmX + side * 7, 5, tmZ - 9),
			P.Frame,
			Enum.Material.Metal,
			training
		)
	end
	box(
		"Awning",
		Vector3.new(16, 0.5, 20),
		at(tmX, 10.2, tmZ),
		Color3.fromRGB(230, 70, 60),
		Enum.Material.Fabric,
		training
	)
	accent("AwningTrim", Vector3.new(16.2, 0.4, 0.4), at(tmX, 9.8, tmZ - 10), training)
	local plaque = Kit.part({
		name = "TrainingPlaque",
		size = Vector3.new(8, 1.6, 0.2),
		cframe = at(tmX, 9, tmZ - 10.1),
		color = P.Ink,
		collide = false,
		parent = training,
	})
	Kit.text(plaque, { text = "TRAINING", color = P.Accent })
	box(
		"Deck",
		Vector3.new(10, 0.3, beltLength + 2),
		at(tmX, 0.15, tmZ),
		P.FrameLight,
		Enum.Material.Metal,
		training
	)
	for side = -1, 1, 2 do
		accent(
			"DeckSkirt",
			Vector3.new(0.4, 0.35, beltLength + 2.2),
			at(tmX + side * 5, 0.18, tmZ),
			training,
			nil,
			Enum.Material.Metal
		)
	end
	Kit.part({
		name = "EntryLine",
		size = Vector3.new(7, 0.05, 0.5),
		cframe = at(tmX, 0.35, tmZ + beltLength / 2 + 0.6),
		color = P.Green,
		material = Enum.Material.Neon,
		collide = false,
		query = false,
		castShadow = false,
		parent = training,
	})
	local belt = box(
		"Belt",
		Vector3.new(7, 0.32, beltLength),
		at(tmX, 0.17, tmZ),
		P.Rubber,
		Enum.Material.Rubber,
		training
	)
	local stripes = Instance.new("Texture")
	stripes.Name = "BeltStripes"
	stripes.Texture = "rbxasset://textures/ui/Scroll/scroll-middle.png"
	stripes.Face = Enum.NormalId.Top
	stripes.StudsPerTileU = 7
	stripes.StudsPerTileV = 1.5
	stripes.Transparency = 0.35
	stripes.Color3 = Color3.fromRGB(150, 156, 170)
	stripes.Parent = belt
	for side = -1, 1, 2 do
		box(
			"Rail",
			Vector3.new(0.4, 0.4, 10),
			at(tmX + side * 4.3, 3.4, tmZ - 2),
			P.FrameLight,
			Enum.Material.Metal,
			training
		)
		box(
			"RailPost",
			Vector3.new(0.4, 3.4, 0.4),
			at(tmX + side * 4.3, 1.7, tmZ - 7),
			P.Frame,
			Enum.Material.Metal,
			training
		)
	end
	-- Console with the speed screen at the front end of the belt (runner faces the road)
	local consoleZ = tmZ - beltLength / 2 - 1.2
	box(
		"ConsolePost",
		Vector3.new(1.2, 4, 1.2),
		at(tmX, 2, consoleZ),
		P.Frame,
		Enum.Material.Metal,
		training
	)
	local speedScreen = Kit.part({
		name = "SpeedScreen",
		size = Vector3.new(6, 3, 0.3),
		cframe = at(tmX, 5, consoleZ) * CFrame.Angles(math.rad(-20), math.pi, 0),
		color = P.Ink,
		parent = training,
	})
	Kit.text(speedScreen, { text = "SPEED", color = P.Accent })
	local zone = Kit.part({
		name = "TrainingZone",
		size = Vector3.new(7, 7, beltLength),
		cframe = at(tmX, 3.7, tmZ),
		transparency = 1,
		collide = false,
		query = false,
		castShadow = false,
		parent = training,
	})

	-----------------------------------------------------------------------
	-- Collect pad and upgrade kiosk (front right)
	local services = Kit.folder("Services", model)
	local collectX, collectZ = 26, -24
	Kit.cylinder(
		"CollectRing",
		at(collectX, 0.15, collectZ),
		10,
		0.3,
		P.Frame,
		Enum.Material.Metal,
		services
	)
	local collect = Kit.cylinder(
		"CollectPad",
		at(collectX, 0.25, collectZ),
		8.4,
		0.3,
		P.Green,
		Enum.Material.Neon,
		services
	)
	collect.CanTouch = true
	local collectLabel = Kit.part({
		name = "CollectLabel",
		size = Vector3.new(7, 0.05, 3),
		cframe = at(collectX, 0.42, collectZ),
		transparency = 1,
		collide = false,
		query = false,
		parent = services,
	})
	Kit.text(collectLabel, { text = "COLLECT", face = Enum.NormalId.Top, color = P.Ink })
	local collectSign = Kit.part({
		name = "CollectSign",
		size = Vector3.new(9, 3.4, 0.4),
		cframe = at(collectX, 8.5, collectZ + 5),
		color = P.Ink,
		parent = services,
	})
	local collectText =
		Kit.text(collectSign, { text = "COLLECT MONEY", color = P.Accent, stroke = true })
	collectText.FontFace =
		Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
	for side = -1, 1, 2 do
		box(
			"SignPost",
			Vector3.new(0.5, 10, 0.5),
			at(collectX + side * 4.2, 5, collectZ + 5.4),
			WOOD,
			Enum.Material.Wood,
			services
		)
	end

	local kioskX, kioskZ = halfX - 6, -22
	local upgradeStation = box(
		"UpgradeStation",
		Vector3.new(3, 4, 6),
		at(kioskX, 2, kioskZ),
		P.Wood,
		Enum.Material.WoodPlanks,
		services
	)
	upgradeStation:SetAttribute("OpenUI", "Upgrades")
	local kioskScreen = Kit.part({
		name = "KioskScreen",
		size = Vector3.new(5.4, 3, 0.3),
		cframe = at(kioskX - 0.6, 5.6, kioskZ)
			* CFrame.Angles(0, math.rad(90), 0)
			* CFrame.Angles(math.rad(-15), 0, 0),
		color = P.Ink,
		parent = services,
	})
	Kit.text(kioskScreen, { text = "UPGRADES", color = P.Accent })

	return {
		index = index,
		model = model,
		cframe = cf,
		floor = floor,
		slots = slots,
		collect = collect,
		lasers = lasers,
		lockButton = lockButton,
		upgradeStation = upgradeStation,
		signLabel = signLabel,
		accents = accents,
		spawn = cf * CFrame.new(0, 3, -halfZ + 8),
		treadmill = belt,
		trainingZone = zone,
		speedScreen = speedScreen,
		doors = doors,
	}
end

---------------------------------------------------------------------------
-- Prestige: the base gets grander as its owner buys upgrades (PlotService picks
-- the level from the total upgrade levels). Everything lives in a "Prestige"
-- folder that is rebuilt from scratch, so going down (rebirth, new owner) works.

Base.PRESTIGE_LEVELS = 4

function Base.applyPrestige(refs: PlotRefs, level: number, color: Color3)
	local old = refs.model:FindFirstChild("Prestige")
	if old then
		old:Destroy()
	end
	if level <= 0 then
		return
	end
	local f = Kit.folder("Prestige", refs.model)
	local size = Layout.PLOT_SIZE
	local halfX, halfZ = size.X / 2, size.Z / 2
	local function at(x: number, y: number, z: number): CFrame
		return refs.cframe * CFrame.new(x, y, z)
	end
	local function part(
		name: string,
		s: Vector3,
		c: CFrame,
		col: Color3,
		material: Enum.Material?
	): Part
		return Kit.part({
			name = name,
			size = s,
			cframe = c,
			color = col,
			material = material or Enum.Material.SmoothPlastic,
			parent = f,
		})
	end
	local function glow(name: string, s: Vector3, c: CFrame): Part
		return Kit.part({
			name = name,
			size = s,
			cframe = c,
			color = color,
			material = Enum.Material.Neon,
			castShadow = false,
			parent = f,
		})
	end
	local gold = Color3.fromRGB(255, 196, 46)
	local wood = Color3.fromRGB(110, 75, 45)

	-- Level 1: flag in the front corner and lanterns along the path
	part(
		"FlagPole",
		Vector3.new(0.6, 16, 0.6),
		at(-halfX + 4, 8, -halfZ + 4),
		Color3.fromRGB(230, 230, 235),
		Enum.Material.Metal
	)
	part(
		"FlagTop",
		Vector3.new(1.2, 1.2, 1.2),
		at(-halfX + 4, 16.4, -halfZ + 4),
		gold,
		Enum.Material.Metal
	).Shape =
		Enum.PartType.Ball
	local flag = glow("Flag", Vector3.new(0.2, 3.4, 6), at(-halfX + 4, 14, -halfZ + 7.2))
	flag.Material = Enum.Material.Fabric
	CollectionService:AddTag(flag, "Pulse")
	for i = 0, 2 do
		for side = -1, 1, 2 do
			local z = -halfZ + 8 + i * 7
			part(
				"LanternPost",
				Vector3.new(0.5, 4, 0.5),
				at(side * 6.2, 2, z),
				wood,
				Enum.Material.Wood
			)
			glow("Lantern", Vector3.new(1.1, 1.1, 1.1), at(side * 6.2, 4.4, z))
		end
	end
	if level < 2 then
		return
	end

	-- Level 2: a round tower beside the house with a glowing roof ring
	local tx, tz = 27, halfZ - 13
	Kit.cylinder(
		"Tower",
		at(tx, 11, tz),
		9,
		22,
		Color3.fromRGB(240, 232, 218),
		Enum.Material.Plaster,
		f
	)
	Kit.cylinder(
		"TowerTop",
		at(tx, 22.6, tz),
		10.4,
		1.2,
		Color3.fromRGB(80, 70, 90),
		Enum.Material.Slate,
		f
	)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		part(
			"Battlement",
			Vector3.new(1.6, 1.8, 1.6),
			at(tx + math.cos(a) * 4.4, 24.1, tz + math.sin(a) * 4.4),
			Color3.fromRGB(240, 232, 218),
			Enum.Material.Plaster
		)
	end
	Kit.cylinder("TowerGlow", at(tx, 21.7, tz), 9.6, 0.5, color, Enum.Material.Neon, f)
	glow("TowerWindow", Vector3.new(2, 3, 0.3), at(tx, 15, tz - 4.55))
	if level < 3 then
		return
	end

	-- Level 3: golden gate (gilded posts, star tops)
	local gateHalf = GATE_WIDTH / 2
	for side = -1, 1, 2 do
		part(
			"GoldCladding",
			Vector3.new(2.6, 12.4, 2.6),
			at(side * (gateHalf + 1), 6.2, -halfZ + 0.3),
			gold,
			Enum.Material.Metal
		)
		local star = glow(
			"GateStar",
			Vector3.new(1.8, 1.8, 0.6),
			at(side * (gateHalf + 1), 14.2, -halfZ + 0.3) * CFrame.Angles(0, 0, math.rad(45))
		)
		star.Color = gold
		CollectionService:AddTag(star, "Pulse")
	end
	part(
		"GoldBeam",
		Vector3.new(GATE_WIDTH + 4.6, 1.6, 2),
		at(0, 11.4, -halfZ + 0.3),
		gold,
		Enum.Material.Metal
	)
	if level < 4 then
		return
	end

	-- Level 4: giant crown on the roof ridge and two spotlights into the sky
	local hz = halfZ - 13
	local crown = at(0, 22.5, hz)
	Kit.cylinder("CrownRing", crown, 9, 2, gold, Enum.Material.Metal, f)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		part(
			"CrownSpike",
			Vector3.new(1.4, 3.4, 1.4),
			crown * CFrame.new(math.cos(a) * 3.8, 2.6, math.sin(a) * 3.8) * CFrame.Angles(0, a, 0),
			gold,
			Enum.Material.Metal
		)
		glow(
			"CrownGem",
			Vector3.new(1, 1, 1),
			crown * CFrame.new(math.cos(a) * 3.8, 4.6, math.sin(a) * 3.8)
		)
	end
	for side = -1, 1, 2 do
		local lamp = part(
			"Spotlight",
			Vector3.new(2, 1.4, 2),
			at(side * (halfX - 5), 0.7, halfZ - 5),
			Color3.fromRGB(50, 52, 60),
			Enum.Material.Metal
		)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.7, 0)
		a0.Parent = lamp
		local sky = Instance.new("Attachment")
		sky.Position = Vector3.new(side * -14, 70, 10)
		sky.Parent = lamp
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = sky
		beam.Width0 = 2
		beam.Width1 = 8
		beam.Color = ColorSequence.new(color)
		beam.Transparency = NumberSequence.new(0.55, 1)
		beam.LightEmission = 1
		beam.FaceCamera = true
		beam.Segments = 4
		beam.Parent = lamp
	end
end

return Base
