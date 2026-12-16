--!strict
-- A player base: one building in the map's architecture kit.
--
-- Local frame (from Layout.plotCFrame): -Z faces the hub and holds the entrance.
--   back half  : display hall, two raised rows of 10 pedestals (slots 1-10 back,
--                11-20 front; upgrades unlock the front row)
--   front left : training room with a treadmill set into the floor
--   front right: collect pad, upgrade kiosk
--   entrance   : sliding glass doors, lock panel, force field used by the lock
-- Floor top is y = 0 everywhere so players walk in from the road without steps.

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
	lasers: { BasePart }, -- the entrance force field (one part), shown while locked
	lockButton: BasePart,
	upgradeStation: BasePart,
	signLabel: TextLabel,
	accents: { BasePart }, -- recoloured with the owner's base colour
	spawn: CFrame,
	-- Training room (wired up by SpeedService)
	treadmill: BasePart, -- the belt
	trainingZone: BasePart, -- invisible volume above the belt
	speedScreen: BasePart, -- console screen in front of the runner
	doors: { BasePart }, -- sliding door panels (open position)
}

local Base = {}

local HEIGHT = 16 -- wall height (roof underside)
local DOOR_WIDTH = 14
local DOOR_HEIGHT = 11
local PILLAR = 1.6
local SLOT_COUNT = 20
local ROW_LENGTH = 10
local PEDESTAL_SPACING = 9

function Base.build(parent: Instance, index: number): PlotRefs
	local cf = Layout.plotCFrame(index)
	local size = Layout.PLOT_SIZE
	local halfX, halfZ = size.X / 2, size.Z / 2

	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y, z)
	end

	local model = Kit.model("Plot" .. index, parent)
	model:SetAttribute("PlotIndex", index)
	local accents: { BasePart } = {}

	local function accent(name: string, s: Vector3, c: CFrame, container: Instance): Part
		local a = Kit.part({
			name = "Accent",
			size = s,
			cframe = c,
			color = P.Accent,
			material = Enum.Material.Neon, -- glowing trim, like the concept art
			castShadow = false,
			parent = container,
		})
		a:SetAttribute("Role", name)
		table.insert(accents, a)
		return a
	end

	-----------------------------------------------------------------------
	-- Foundation
	local shell = Kit.folder("Shell", model)
	local floor = Kit.part({
		name = "Floor",
		size = Vector3.new(size.X, 2, size.Z),
		cframe = at(0, -1, 0),
		color = P.Floor,
		material = Enum.Material.Concrete,
		parent = shell,
	})
	model.PrimaryPart = floor
	Kit.part({
		name = "Plinth",
		size = Vector3.new(size.X + 2, 3, size.Z + 2),
		cframe = at(0, -1.6, 0),
		color = P.StoneDark,
		material = Enum.Material.Cobblestone,
		parent = shell,
	})
	Kit.part({
		name = "Underside",
		size = Vector3.new(size.X - 6, 10, size.Z - 6),
		cframe = at(0, -8, 0),
		color = Color3.fromRGB(120, 95, 70),
		material = Enum.Material.Rock,
		parent = shell,
	})
	-- Wooden walkway from the door to the display hall
	Kit.part({
		name = "Walkway",
		size = Vector3.new(10, 0.1, 50),
		cframe = at(0, 0.05, -halfZ + 25),
		color = P.Wood,
		material = Enum.Material.WoodPlanks,
		collide = false,
		parent = shell,
	})

	-----------------------------------------------------------------------
	-- Walls: stone base course, glass above, dark metal pillars, top band
	local function wallRun(name: string, from: Vector3, to: Vector3, glass: boolean)
		-- from/to are local points at floor level along one wall line
		local length = (to - from).Magnitude
		local mid = (from + to) / 2
		local look = CFrame.lookAt(mid, to)
		local base = cf * look
		local thick = 2
		Kit.part({
			name = name .. "Base",
			size = Vector3.new(thick, 3, length),
			cframe = base * CFrame.new(0, 1.5, 0),
			color = P.StoneDark,
			material = Enum.Material.Cobblestone,
			parent = shell,
		})
		if glass then
			Kit.glass(
				name .. "Glass",
				Vector3.new(0.4, HEIGHT - 5, length),
				base * CFrame.new(0, 3 + (HEIGHT - 5) / 2, 0),
				shell
			)
		else
			Kit.part({
				name = name .. "Upper",
				size = Vector3.new(thick, HEIGHT - 5, length),
				cframe = base * CFrame.new(0, 3 + (HEIGHT - 5) / 2, 0),
				color = P.Stone,
				material = Enum.Material.Plaster,
				parent = shell,
			})
		end
		Kit.part({
			name = name .. "Band",
			size = Vector3.new(thick + 0.4, 2, length),
			cframe = base * CFrame.new(0, HEIGHT - 1, 0),
			color = P.Frame,
			material = Enum.Material.Metal,
			parent = shell,
		})
	end

	local doorHalf = DOOR_WIDTH / 2
	wallRun("BackWall", Vector3.new(-halfX, 0, halfZ), Vector3.new(halfX, 0, halfZ), false)
	wallRun("LeftWall", Vector3.new(-halfX, 0, -halfZ), Vector3.new(-halfX, 0, halfZ), true)
	wallRun("RightWall", Vector3.new(halfX, 0, -halfZ), Vector3.new(halfX, 0, halfZ), true)
	wallRun(
		"FrontWallL",
		Vector3.new(-halfX, 0, -halfZ),
		Vector3.new(-doorHalf - 1.2, 0, -halfZ),
		true
	)
	wallRun(
		"FrontWallR",
		Vector3.new(doorHalf + 1.2, 0, -halfZ),
		Vector3.new(halfX, 0, -halfZ),
		true
	)

	-- Pillars at corners and every 12 studs along each wall
	local pillars = Kit.folder("Pillars", model)
	local function pillar(x: number, z: number)
		Kit.part({
			name = "Pillar",
			size = Vector3.new(PILLAR, HEIGHT, PILLAR),
			cframe = at(x, HEIGHT / 2, z),
			color = P.Frame,
			material = Enum.Material.Metal,
			parent = pillars,
		})
	end
	for x = -halfX, halfX, 12 do
		pillar(x, halfZ)
		if math.abs(x) > doorHalf + 2 then
			pillar(x, -halfZ)
		end
	end
	for z = -halfZ + 12, halfZ - 12, 12 do
		pillar(-halfX, z)
		pillar(halfX, z)
	end

	-- Gold accent line running round the top band (takes the base colour)
	local accentY = HEIGHT - 2.2
	accent("Trim", Vector3.new(size.X + 0.8, 0.5, 0.3), at(0, accentY, -halfZ - 1.25), shell)
	accent("Trim", Vector3.new(size.X + 0.8, 0.5, 0.3), at(0, accentY, halfZ + 1.25), shell)
	accent("Trim", Vector3.new(0.3, 0.5, size.Z + 0.8), at(-halfX - 1.25, accentY, 0), shell)
	accent("Trim", Vector3.new(0.3, 0.5, size.Z + 0.8), at(halfX + 1.25, accentY, 0), shell)

	-----------------------------------------------------------------------
	-- Entrance
	local entrance = Kit.folder("Entrance", model)
	for side = -1, 1, 2 do
		Kit.part({
			name = "DoorPost",
			size = Vector3.new(2.4, HEIGHT, 2.6),
			cframe = at(side * (doorHalf + 1.2), HEIGHT / 2, -halfZ),
			color = P.Frame,
			material = Enum.Material.Metal,
			parent = entrance,
		})
	end
	Kit.part({
		name = "Lintel",
		size = Vector3.new(DOOR_WIDTH, HEIGHT - DOOR_HEIGHT, 2.6),
		cframe = at(0, DOOR_HEIGHT + (HEIGHT - DOOR_HEIGHT) / 2, -halfZ),
		color = P.Frame,
		material = Enum.Material.Metal,
		parent = entrance,
	})
	accent(
		"DoorTrim",
		Vector3.new(DOOR_WIDTH + 4.8, 0.4, 0.3),
		at(0, DOOR_HEIGHT + 0.2, -halfZ - 1.4),
		entrance
	)
	-- Sliding door panels, parked open behind the front glass
	local doors: { BasePart } = {}
	for side = -1, 1, 2 do
		local panel = Kit.glass(
			"Door",
			Vector3.new(doorHalf, DOOR_HEIGHT - 0.4, 0.3),
			at(side * (doorHalf + doorHalf / 2 + 1), DOOR_HEIGHT / 2, -halfZ + 1.4),
			entrance
		)
		panel.Transparency = 0.6
		panel.CanCollide = false -- visual only: the owner walks through, the field stops intruders
		panel:SetAttribute("OpenCFrame", panel.CFrame)
		panel:SetAttribute("ClosedCFrame", at(side * doorHalf / 2, DOOR_HEIGHT / 2, -halfZ + 1.4))
		local frame = Instance.new("SelectionBox")
		frame.Adornee = panel
		frame.Color3 = P.Frame
		frame.LineThickness = 0.08
		frame.SurfaceTransparency = 1
		frame.Parent = panel
		table.insert(doors, panel)
	end
	-- Force field filling the doorway (PlotService shows it while locked)
	local field = Kit.part({
		name = "Laser",
		size = Vector3.new(DOOR_WIDTH, DOOR_HEIGHT, 0.4),
		cframe = at(0, DOOR_HEIGHT / 2, -halfZ),
		color = P.Red,
		material = Enum.Material.Neon,
		transparency = 1,
		collide = false,
		query = false,
		touch = true,
		castShadow = false,
		parent = entrance,
	})
	-- Red carpet and stone landing outside the door
	Kit.part({
		name = "Landing",
		size = Vector3.new(DOOR_WIDTH + 10, 1, Layout.PLOT_LANDING - 1),
		cframe = at(0, -0.5, -halfZ - 1 - (Layout.PLOT_LANDING - 1) / 2),
		color = P.StoneDark,
		material = Enum.Material.Cobblestone,
		parent = entrance,
	})
	Kit.part({
		name = "Carpet",
		-- top at 0.14, above the walkway (0.1), so the two never share a plane
		size = Vector3.new(DOOR_WIDTH - 4, 0.14, 18),
		cframe = at(0, 0.07, -halfZ - 1),
		color = Color3.fromRGB(196, 40, 40),
		material = Enum.Material.Fabric,
		collide = false,
		parent = entrance,
	})
	-- Planters flanking the entrance
	for side = -1, 1, 2 do
		local x = side * (doorHalf + 6)
		Kit.part({
			name = "Planter",
			size = Vector3.new(4, 2.4, 4),
			cframe = at(x, 1.2, -halfZ - 5),
			color = P.Stone,
			material = Enum.Material.Concrete,
			parent = entrance,
		})
		Kit.part({
			name = "Hedge",
			size = Vector3.new(3.4, 3, 3.4),
			cframe = at(x, 3.7, -halfZ - 5),
			color = P.Grass,
			material = Enum.Material.Grass,
			parent = entrance,
		})
	end
	-- Street lamps at the corners of the landing
	for side = -1, 1, 2 do
		Landmarks.lamp(entrance, (cf * CFrame.new(side * (doorHalf + 3), 0, -halfZ - 7.5)).Position)
	end
	-- Lock panel just inside, right of the door
	local lockButton = Kit.part({
		name = "LockButton",
		size = Vector3.new(3, 5, 1.2),
		cframe = at(doorHalf + 4, 2.5, -halfZ + 2.2),
		color = P.Frame,
		material = Enum.Material.Metal,
		parent = entrance,
	})
	local lockFace = Kit.part({
		name = "LockFace",
		size = Vector3.new(2.4, 2.4, 0.2),
		cframe = at(doorHalf + 4, 3.2, -halfZ + 2.2 + 0.65) * CFrame.Angles(0, math.pi, 0),
		color = P.Red,
		material = Enum.Material.Neon,
		collide = false,
		parent = entrance,
	})
	Kit.text(lockFace, { text = "LOCK", color = P.Cream })

	-----------------------------------------------------------------------
	-- Roof: solid perimeter ring, glass skylight, name sign over the entrance
	local roof = Kit.folder("Roof", model)
	local ring = 8
	local roofY = HEIGHT + 0.5
	local function roofSlab(name: string, s: Vector3, c: CFrame)
		Kit.part({
			name = name,
			size = s,
			cframe = c,
			color = P.FrameLight,
			material = Enum.Material.Concrete,
			parent = roof,
		})
	end
	roofSlab("RoofFront", Vector3.new(size.X + 3, 1, ring), at(0, roofY, -halfZ + ring / 2 - 1.5))
	roofSlab("RoofBack", Vector3.new(size.X + 3, 1, ring), at(0, roofY, halfZ - ring / 2 + 1.5))
	roofSlab(
		"RoofLeft",
		Vector3.new(ring, 1, size.Z - 2 * ring + 3),
		at(-halfX + ring / 2 - 1.5, roofY, 0)
	)
	roofSlab(
		"RoofRight",
		Vector3.new(ring, 1, size.Z - 2 * ring + 3),
		at(halfX - ring / 2 + 1.5, roofY, 0)
	)
	Kit.glass(
		"Skylight",
		Vector3.new(size.X - 2 * ring + 3, 0.4, size.Z - 2 * ring + 3),
		at(0, roofY, 0),
		roof
	)
	-- Skylight mullions
	for x = -halfX + ring + 12, halfX - ring - 12, 12 do
		Kit.part({
			name = "Mullion",
			size = Vector3.new(0.6, 0.8, size.Z - 2 * ring + 3),
			cframe = at(x, roofY, 0),
			color = P.Frame,
			material = Enum.Material.Metal,
			query = false,
			parent = roof,
		})
	end
	-- Parapet with the name sign above the entrance
	local signPart = Kit.part({
		name = "NameSign",
		size = Vector3.new(34, 5, 1),
		cframe = at(0, HEIGHT + 3.5, -halfZ - 1),
		color = P.Ink,
		material = Enum.Material.SmoothPlastic,
		parent = roof,
	})
	local signLabel = Kit.text(
		signPart,
		{ text = "AVAILABLE", color = Color3.fromRGB(235, 245, 255), stroke = true }
	)
	signLabel.FontFace =
		Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
	signLabel.Name = "FrontLabel"
	local signGlow = Instance.new("UIGradient")
	signGlow.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 200, 255))
	signGlow.Rotation = 90
	signGlow.Parent = signLabel
	-- Gold crown on top of the sign
	local crownCf = at(0, HEIGHT + 7.2, -halfZ - 1)
	Kit.cylinder("CrownBand", crownCf, 4.4, 1.2, P.Accent, Enum.Material.Metal, roof)
	for i = -2, 2 do
		Kit.part({
			name = "CrownSpike",
			size = Vector3.new(0.7, 1.6 - math.abs(i) * 0.25, 0.7),
			cframe = crownCf * CFrame.new(i * 0.95, 1.2, 0) * CFrame.Angles(0, math.rad(45), 0),
			color = P.Accent,
			material = Enum.Material.Metal,
			parent = roof,
		})
	end
	Kit.part({
		name = "CrownGem",
		size = Vector3.new(0.6, 0.6, 0.3),
		cframe = crownCf * CFrame.new(0, 0, -2.25),
		color = P.Red,
		material = Enum.Material.Neon,
		parent = roof,
	})
	accent("SignTrim", Vector3.new(34.6, 0.4, 1.2), at(0, HEIGHT + 1, -halfZ - 1), roof)
	accent("SignTrim", Vector3.new(34.6, 0.4, 1.2), at(0, HEIGHT + 6, -halfZ - 1), roof)

	-----------------------------------------------------------------------
	-- Interior lighting
	local lights = Kit.folder("Lights", model)
	for _, z in { -22, -4, 14, 28 } do
		Kit.ceilingLight(at(0, HEIGHT - 0.4, z), size.X - 12, lights)
	end

	-----------------------------------------------------------------------
	-- Gallery backdrop: warm wood panelling behind the pedestals, one bay per column
	local backdrop = Kit.folder("Backdrop", model)
	local panelZ = halfZ - 1.15
	Kit.part({
		name = "Panelling",
		size = Vector3.new(size.X - 2.4, 8, 0.3),
		cframe = at(0, 7, panelZ),
		color = P.Wood,
		material = Enum.Material.WoodPlanks,
		parent = backdrop,
	})
	for column = 0, ROW_LENGTH do
		local x = (column - ROW_LENGTH / 2) * PEDESTAL_SPACING
		Kit.part({
			name = "PanelDivider",
			size = Vector3.new(0.5, 8, 0.4),
			cframe = at(x, 7, panelZ - 0.1),
			color = P.WoodDark,
			material = Enum.Material.Wood,
			parent = backdrop,
		})
	end
	Kit.part({
		name = "PanelCap",
		size = Vector3.new(size.X - 2.4, 0.4, 0.8),
		cframe = at(0, 11.2, panelZ - 0.2),
		color = P.WoodDark,
		material = Enum.Material.Wood,
		parent = backdrop,
	})
	local hallSign = Kit.part({
		name = "HallSign",
		size = Vector3.new(24, 2.6, 0.3),
		cframe = at(0, 13.1, panelZ - 0.1),
		color = P.Ink,
		parent = backdrop,
	})
	local hallText = Kit.text(
		hallSign,
		{ text = "PAPA FRITAS", color = Color3.fromRGB(235, 245, 255), stroke = true }
	)
	hallText.FontFace =
		Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)

	-- Display hall: two tiers of pedestals along the back wall
	local hall = Kit.folder("DisplayHall", model)
	local slotsFolder = Kit.folder("Slots", model)
	local slots: { BasePart } = {}
	local rows = {
		{ z = halfZ - 7, top = 1.6 }, -- back row (slots 1-10)
		{ z = halfZ - 18, top = 0.8 }, -- front row (slots 11-20)
	}
	for _, row in rows do
		Kit.part({
			name = "Tier",
			size = Vector3.new(size.X - 4, row.top, 10),
			cframe = at(0, row.top / 2, row.z),
			color = P.Cream,
			material = Enum.Material.Marble,
			parent = hall,
		})
		accent(
			"TierEdge",
			Vector3.new(size.X - 4, 0.15, 0.3),
			at(0, row.top - 0.07, row.z - 5.1),
			hall
		)
	end
	for i = 1, SLOT_COUNT do
		local row = rows[(i - 1) // ROW_LENGTH + 1]
		local column = (i - 1) % ROW_LENGTH
		local x = (column - (ROW_LENGTH - 1) / 2) * PEDESTAL_SPACING
		local pedestalTop = row.top + 1.2
		Kit.cylinder(
			"Pedestal",
			at(x, row.top + 0.6, row.z),
			6.2,
			1.2,
			P.Frame,
			Enum.Material.Metal,
			hall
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
	-- Training room (front left)
	local training = Kit.folder("TrainingRoom", model)
	local roomMinX, roomMaxX = -halfX + 1, -14
	local roomMinZ, roomMaxZ = -halfZ + 1, 6
	local roomCx = (roomMinX + roomMaxX) / 2
	local roomCz = (roomMinZ + roomMaxZ) / 2
	Kit.part({
		name = "RubberFloor",
		size = Vector3.new(roomMaxX - roomMinX, 0.1, roomMaxZ - roomMinZ),
		cframe = at(roomCx, 0.05, roomCz),
		color = Color3.fromRGB(96, 101, 114),
		material = Enum.Material.Rubber,
		collide = false,
		parent = training,
	})
	-- Low glass partition with a metal cap (open towards the walkway)
	local function partition(from: Vector3, to: Vector3)
		local mid = (from + to) / 2
		local look = cf * CFrame.lookAt(mid, to)
		local length = (to - from).Magnitude
		Kit.glass(
			"Partition",
			Vector3.new(0.3, 3.6, length),
			look * CFrame.new(0, 1.8, 0),
			training
		)
		Kit.part({
			name = "PartitionCap",
			size = Vector3.new(0.5, 0.3, length),
			cframe = look * CFrame.new(0, 3.75, 0),
			color = P.Frame,
			material = Enum.Material.Metal,
			parent = training,
		})
	end
	partition(Vector3.new(roomMinX, 0, roomMaxZ), Vector3.new(roomMaxX, 0, roomMaxZ))
	partition(Vector3.new(roomMaxX, 0, roomMinZ + 14), Vector3.new(roomMaxX, 0, roomMaxZ))
	local plaque = Kit.part({
		name = "TrainingPlaque",
		size = Vector3.new(8, 1.6, 0.2),
		cframe = at(roomCx, 5, roomMaxZ) * CFrame.Angles(0, math.pi, 0),
		color = P.Ink,
		collide = false,
		parent = training,
	})
	Kit.text(plaque, { text = "TRAINING", color = P.Accent })

	-- Treadmill: belt flush with the floor, runner faces the hub (local -Z)
	local tmX, tmZ = roomCx, roomCz + 2
	local beltLength = 18
	Kit.part({
		name = "Deck",
		size = Vector3.new(10, 0.3, beltLength + 2),
		cframe = at(tmX, 0.15, tmZ),
		color = P.FrameLight,
		material = Enum.Material.Metal,
		parent = training,
	})
	-- Gold skirt along both sides of the deck and a green "step on" line at the back
	for side = -1, 1, 2 do
		accent(
			"DeckSkirt",
			Vector3.new(0.4, 0.35, beltLength + 2.2),
			at(tmX + side * 5, 0.18, tmZ),
			training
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
	local belt = Kit.part({
		name = "Belt",
		size = Vector3.new(7, 0.32, beltLength),
		cframe = at(tmX, 0.17, tmZ),
		color = P.Rubber,
		material = Enum.Material.Rubber,
		parent = training,
	})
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
		Kit.part({
			name = "Rail",
			size = Vector3.new(0.4, 0.4, 12),
			cframe = at(tmX + side * 4.3, 3.4, tmZ - 2),
			color = P.FrameLight,
			material = Enum.Material.Metal,
			parent = training,
		})
		Kit.part({
			name = "RailPost",
			size = Vector3.new(0.4, 3.4, 0.4),
			cframe = at(tmX + side * 4.3, 1.7, tmZ - 8),
			color = P.Frame,
			material = Enum.Material.Metal,
			parent = training,
		})
	end
	-- Console with the speed screen at the front end of the belt
	local consoleZ = tmZ - beltLength / 2 - 1.5
	Kit.part({
		name = "ConsolePost",
		size = Vector3.new(1.2, 4, 1.2),
		cframe = at(tmX, 2, consoleZ),
		color = P.Frame,
		material = Enum.Material.Metal,
		parent = training,
	})
	local speedScreen = Kit.part({
		name = "SpeedScreen",
		size = Vector3.new(6, 3, 0.3),
		cframe = at(tmX, 5, consoleZ) * CFrame.Angles(math.rad(-20), math.pi, 0),
		color = P.Ink,
		material = Enum.Material.SmoothPlastic,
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
	local collectX, collectZ = 24, -halfZ + 14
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
	-- Hanging "COLLECT MONEY" board over the pad
	local collectSign = Kit.part({
		name = "CollectSign",
		size = Vector3.new(9, 3.4, 0.4),
		cframe = at(collectX, 10.5, collectZ),
		color = P.Ink,
		parent = services,
	})
	local collectText =
		Kit.text(collectSign, { text = "COLLECT MONEY", color = P.Accent, stroke = true })
	collectText.FontFace =
		Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
	for side = -1, 1, 2 do
		Kit.part({
			name = "SignChain",
			size = Vector3.new(0.12, HEIGHT - 12.2, 0.12),
			cframe = at(collectX + side * 3.6, (HEIGHT + 12.2) / 2, collectZ),
			color = P.Frame,
			material = Enum.Material.Metal,
			parent = services,
		})
	end

	local kioskX, kioskZ = halfX - 6, -6
	local upgradeStation = Kit.part({
		name = "UpgradeStation",
		size = Vector3.new(3, 4, 6),
		cframe = at(kioskX, 2, kioskZ),
		color = P.Wood,
		material = Enum.Material.WoodPlanks,
		parent = services,
	})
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
		lasers = { field },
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

return Base
