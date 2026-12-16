--!strict
-- Biome set pieces on top of Road's ground and scenery: the village of Fry Valley,
-- the skyline of Fry City, the factories of the Lava Empire, the transitions between
-- zones (ice tunnel, canyon gate, blended ground), road markings and signposts.
-- Everything stays out of the meadow beside the road (|x| < MEADOW) except the
-- road furniture, so wild-Papa chases are never blocked.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local Papas = require(Shared:WaitForChild("Config"):WaitForChild("Papas"))
local PapaModels = require(Shared:WaitForChild("PapaModels"))
local Kit = require(script.Parent.Kit)
local Landmarks = require(script.Parent.Landmarks)
local Road = require(script.Parent.Road)

local Biomes = {}

local HALF_ROAD = Layout.ROAD_WIDTH / 2
local HALF = Layout.HALF_WIDTH
local INK = Kit.Palette.Ink
local HEAVY = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)

---------------------------------------------------------------------------
-- Helpers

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

local function glow(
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

-- Text on both big faces of a board.
local function boardText(board: BasePart, text: string, color: Color3, background: Color3?)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local label = Kit.text(
			board,
			{ text = text, face = face, color = color, background = background, stroke = true }
		)
		label.FontFace = HEAVY
	end
end

-- Frame that faces the road from a point beside it.
local function facingRoad(s: number, x: number): CFrame
	local position = Layout.point(s, x)
	return CFrame.lookAt(position, Layout.point(s, 0))
end

local function spin(model: Model, pivot: CFrame, speed: number, axis: Vector3)
	model.WorldPivot = pivot
	model:SetAttribute("SpinSpeed", speed)
	model:SetAttribute("SpinAxis", axis)
	CollectionService:AddTag(model, "Spin")
end

local function pulse(part: BasePart)
	CollectionService:AddTag(part, "Pulse")
end

-- A Papa statue (stone or gold) on a plinth.
local function papaStatue(
	parent: Instance,
	cf: CFrame,
	id: string,
	scale: number,
	color: Color3,
	material: Enum.Material
)
	local def = Papas.get(id)
	if not def then
		return
	end
	box(
		parent,
		"Plinth",
		Vector3.new(7, 4, 7) * scale * 0.5,
		cf * CFrame.new(0, scale, 0),
		Color3.fromRGB(60, 45, 45),
		Enum.Material.Basalt
	)
	local model = PapaModels.build(def, { scale = scale, effects = false })
	model.Name = "PapaStatue"
	model:PivotTo(cf * CFrame.new(0, scale * 2 + PapaModels.FOOT_OFFSET * def.scale * scale, 0))
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Color = color
			d.Material = material
			if d:IsA("MeshPart") then
				pcall(function()
					d.TextureID = ""
				end)
			end
		elseif
			d:IsA("Decal")
			or d:IsA("SurfaceGui")
			or d:IsA("ParticleEmitter")
			or d:IsA("SurfaceAppearance")
			or d:IsA("Light")
		then
			d:Destroy()
		end
	end
	model:SetAttribute("Recolor", true)
	model.Parent = parent
end

---------------------------------------------------------------------------
-- Road furniture (every zone)

-- Dashed centre line, skipping arches' bases is not needed (they are off the road).
function Biomes.centreLine(parent: Instance, s0: number, s1: number, color: Color3)
	local f = Kit.folder("CentreLine", parent)
	local s = s0 + 6
	while s < s1 - 6 do
		Kit.part({
			name = "Dash",
			size = Vector3.new(0.8, 0.05, 6),
			cframe = CFrame.new(0, 0.125, -s),
			color = color,
			material = Enum.Material.SmoothPlastic,
			collide = false,
			query = false,
			castShadow = false,
			parent = f,
		})
		s += 14
	end
end

-- Wooden signpost with arrow boards (towards home and towards the next zone).
function Biomes.signpost(parent: Instance, s: number, side: number, back: string, forward: string?)
	local m = Kit.model("Signpost", parent)
	local x = side * (HALF_ROAD + 6)
	box(
		m,
		"Post",
		Vector3.new(0.8, 10, 0.8),
		CFrame.new(x, 5, -s),
		Color3.fromRGB(110, 75, 45),
		Enum.Material.Wood
	)
	-- boards face across the road and point up (+Z, home) or down (-Z) the road
	local function arrow(y: number, text: string, dir: number, color: Color3)
		local board = box(
			m,
			"Arrow",
			Vector3.new(0.4, 1.8, 10),
			CFrame.new(x, y, -s - dir * 4),
			color,
			Enum.Material.WoodPlanks
		)
		-- diamond tip (a square turned 45 degrees) at the pointing end
		box(
			m,
			"ArrowTip",
			Vector3.new(0.4, 1.3, 1.3),
			CFrame.new(x, y, -s - dir * 9) * CFrame.Angles(math.rad(45), 0, 0),
			color,
			Enum.Material.WoodPlanks
		)
		for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
			local label = Kit.text(
				board,
				{ text = text, face = face, color = Color3.fromRGB(255, 250, 235), stroke = true }
			)
			label.FontFace = HEAVY
		end
	end
	arrow(8, back, -1, Color3.fromRGB(70, 150, 230))
	if forward then
		arrow(5.6, forward, 1, Color3.fromRGB(235, 120, 40))
	end
end

-- Soft transition into the next zone: blended ground across the boundary and a
-- few patches of the next zone's ground poking into this one.
function Biomes.blend(parent: Instance, s: number, from: Road.Style, to: Road.Style, seed: number)
	local random = Random.new(seed)
	local mid = from.ground:Lerp(to.ground, 0.5)
	for side = -1, 1, 2 do
		local x0, x1 = HALF_ROAD + 1.2, HALF
		Kit.part({
			name = "Blend",
			size = Vector3.new(x1 - x0, 0.1, 24),
			cframe = CFrame.new(side * (x0 + x1) / 2, -0.27, -s),
			color = mid,
			material = to.groundMat,
			parent = parent,
		})
	end
	for _ = 1, 10 do
		local side = if random:NextNumber() < 0.5 then -1 else 1
		local p = Layout.point(
			s - random:NextNumber(14, 50),
			side * random:NextNumber(HALF_ROAD + 8, HALF - 10)
		)
		Kit.cylinder(
			"Patch",
			CFrame.new(p.X, -0.27, p.Z),
			random:NextNumber(8, 18),
			0.1,
			to.ground,
			to.groundMat,
			parent
		)
	end
end

---------------------------------------------------------------------------
-- Fry Valley: a little village with cottages, fry stands, a stream and bridges

local COTTAGE_COLORS = {
	Color3.fromRGB(250, 235, 200),
	Color3.fromRGB(255, 205, 150),
	Color3.fromRGB(205, 230, 250),
	Color3.fromRGB(240, 200, 220),
	Color3.fromRGB(215, 240, 200),
}

local function cottage(parent: Instance, cf: CFrame, seed: number)
	local random = Random.new(seed)
	local m = Kit.model("Cottage", parent)
	local w, d, h = random:NextNumber(14, 18), random:NextNumber(12, 15), random:NextNumber(9, 11)
	local wall = COTTAGE_COLORS[seed % #COTTAGE_COLORS + 1]
	local roof = if seed % 2 == 0 then Color3.fromRGB(200, 70, 55) else Color3.fromRGB(80, 110, 170)
	box(m, "Walls", Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, 0), wall, Enum.Material.Plaster)
	box(
		m,
		"Base",
		Vector3.new(w + 0.8, 1, d + 0.8),
		cf * CFrame.new(0, 0.5, 0),
		Color3.fromRGB(150, 140, 130),
		Enum.Material.Cobblestone
	)
	for side = -1, 1, 2 do
		Kit.wedge({
			name = "Roof",
			size = Vector3.new(w + 2, 6, d / 2 + 1),
			cframe = cf
				* CFrame.new(0, h + 3, side * (d / 4 + 0.5))
				* CFrame.Angles(0, if side < 0 then 0 else math.pi, 0),
			color = roof,
			material = Enum.Material.Slate,
			parent = m,
		})
	end
	box(
		m,
		"Door",
		Vector3.new(3.4, 6, 0.3),
		cf * CFrame.new(0, 3.5, -d / 2 - 0.1),
		Color3.fromRGB(120, 75, 40),
		Enum.Material.WoodPlanks
	)
	for side = -1, 1, 2 do
		box(
			m,
			"Window",
			Vector3.new(2.6, 2.6, 0.2),
			cf * CFrame.new(side * (w / 4 + 1), h * 0.6, -d / 2 - 0.1),
			Color3.fromRGB(255, 226, 170),
			Enum.Material.Glass
		)
		box(
			m,
			"Shutter",
			Vector3.new(0.6, 2.8, 0.3),
			cf * CFrame.new(side * (w / 4 + 1) + side * 1.7, h * 0.6, -d / 2 - 0.15),
			roof
		)
		box(
			m,
			"FlowerBox",
			Vector3.new(3, 0.6, 0.8),
			cf * CFrame.new(side * (w / 4 + 1), h * 0.6 - 1.7, -d / 2 - 0.5),
			Color3.fromRGB(255, 110, 140),
			Enum.Material.Fabric
		)
	end
	box(
		m,
		"Chimney",
		Vector3.new(1.8, 5, 1.8),
		cf * CFrame.new(w / 4, h + 4, d / 5),
		Color3.fromRGB(160, 90, 70),
		Enum.Material.Brick
	)
end

-- Fry stand: striped awning, counter, a huge fry cone on top.
local function fryStand(parent: Instance, cf: CFrame, title: string, seed: number)
	local m = Kit.model("FryStand", parent)
	local stripe = if seed % 2 == 0
		then Color3.fromRGB(226, 50, 31)
		else Color3.fromRGB(60, 140, 230)
	box(
		m,
		"Counter",
		Vector3.new(12, 4, 5),
		cf * CFrame.new(0, 2, 0),
		Color3.fromRGB(250, 240, 220),
		Enum.Material.WoodPlanks
	)
	box(
		m,
		"Back",
		Vector3.new(12, 9, 1),
		cf * CFrame.new(0, 4.5, 4),
		Color3.fromRGB(250, 240, 220),
		Enum.Material.WoodPlanks
	)
	for i = 0, 5 do
		Kit.wedge({
			name = "Awning",
			size = Vector3.new(2, 1.6, 5),
			cframe = cf * CFrame.new(-5 + i * 2, 8.6, -1.5),
			color = if i % 2 == 0 then stripe else Color3.new(1, 1, 1),
			material = Enum.Material.Fabric,
			parent = m,
		})
	end
	for side = -1, 1, 2 do
		box(
			m,
			"Pole",
			Vector3.new(0.5, 8, 0.5),
			cf * CFrame.new(side * 5.7, 4, -3.6),
			Color3.fromRGB(110, 75, 45),
			Enum.Material.Wood
		)
	end
	local sign = box(m, "Sign", Vector3.new(11, 2.2, 0.4), cf * CFrame.new(0, 10.8, 3.6), INK)
	boardText(sign, title, Color3.fromRGB(255, 210, 60))
	-- giant fry cone
	box(m, "Cone", Vector3.new(4, 4, 4), cf * CFrame.new(0, 14, 3.6), Color3.fromRGB(226, 50, 31))
	for i = -1, 1 do
		for j = -1, 1, 2 do
			box(
				m,
				"Fry",
				Vector3.new(0.8, 5, 0.8),
				cf * CFrame.new(i * 1.1, 17.5, 3.6 + j * 0.8) * CFrame.Angles(0, 0, i * 0.15),
				Color3.fromRGB(255, 205, 70)
			)
		end
	end
end

-- Stream across the valley with a wooden bridge where the road crosses.
local function stream(parent: Instance, s: number)
	local water = Color3.fromRGB(90, 170, 240)
	for side = -1, 1, 2 do
		local x0, x1 = HALF_ROAD + 1.2, HALF
		local part = Kit.part({
			name = "Stream",
			size = Vector3.new(x1 - x0, 0.2, 12),
			cframe = CFrame.new(side * (x0 + x1) / 2, -0.2, -s),
			color = water,
			material = Enum.Material.Glass,
			transparency = 0.15,
			collide = false,
			parent = parent,
		})
		part.CanQuery = false
		-- small footbridges further out
		for _, bx in { 90, 150 } do
			box(
				parent,
				"FootBridge",
				Vector3.new(6, 0.6, 16),
				CFrame.new(side * bx, 0.3, -s),
				Color3.fromRGB(160, 110, 65),
				Enum.Material.WoodPlanks
			)
		end
	end
	-- road bridge railings
	for side = -1, 1, 2 do
		box(
			parent,
			"BridgeRail",
			Vector3.new(0.6, 2.4, 16),
			CFrame.new(side * (HALF_ROAD + 0.4), 1.2, -s),
			Color3.fromRGB(160, 110, 65),
			Enum.Material.Wood
		)
		for k = -1, 1 do
			box(
				parent,
				"BridgePost",
				Vector3.new(1, 3, 1),
				CFrame.new(side * (HALF_ROAD + 0.4), 1.5, -s + k * 7.5),
				Color3.fromRGB(120, 80, 45),
				Enum.Material.Wood
			)
		end
	end
end

function Biomes.valley(parent: Instance, s0: number, _s1: number, seed: number)
	local random = Random.new(seed)
	local f = Kit.folder("Village", parent)
	stream(f, s0 + 150)
	local spots = {
		{ s0 + 40, 1 },
		{ s0 + 95, 1 },
		{ s0 + 200, 1 },
		{ s0 + 255, 1 },
		{ s0 + 120, -1 },
		{ s0 + 270, -1 },
	}
	for i, spot in spots do
		local x = spot[2] * random:NextNumber(72, 84)
		if Road.isFree(Layout.point(spot[1], x)) then
			cottage(f, facingRoad(spot[1], x), seed + i)
			Road.reserve(Layout.point(spot[1], x), 14)
		end
	end
	fryStand(f, facingRoad(s0 + 25, -72), "FRESH FRIES", 1)
	fryStand(f, facingRoad(s0 + 185, 74), "PAPA SNACKS", 2)
	Road.reserve(Layout.point(s0 + 25, -72), 10)
	Road.reserve(Layout.point(s0 + 185, 74), 10)
	for k = 0, 5 do
		Landmarks.flowerBed(
			f,
			Layout.point(s0 + 30 + k * 45, (if k % 2 == 0 then 1 else -1) * 64),
			seed + k
		)
	end
end

---------------------------------------------------------------------------
-- Fry City: skyline with neon fry signs, billboards, a crossroads with traffic

local TOWER_COLORS = {
	Color3.fromRGB(90, 110, 150),
	Color3.fromRGB(200, 120, 90),
	Color3.fromRGB(230, 220, 205),
	Color3.fromRGB(70, 75, 95),
	Color3.fromRGB(140, 170, 200),
	Color3.fromRGB(180, 90, 130),
}
local SIGNS = {
	"FRY KING",
	"SPUD BANK",
	"KETCHUP CO.",
	"CRISPY TOWER",
	"PAPA BURGER",
	"FRITA MALL",
	"SALT & CO.",
	"MEGA FRIES",
}
local SIGN_COLORS = {
	Color3.fromRGB(255, 200, 60),
	Color3.fromRGB(255, 90, 90),
	Color3.fromRGB(110, 220, 255),
	Color3.fromRGB(255, 120, 220),
	Color3.fromRGB(140, 255, 140),
}

local function tower(parent: Instance, cf: CFrame, seed: number)
	local random = Random.new(seed)
	local m = Kit.model("Tower", parent)
	local w, d = random:NextNumber(24, 32), random:NextNumber(22, 28)
	local h = random:NextNumber(40, 90)
	local color = TOWER_COLORS[seed % #TOWER_COLORS + 1]
	box(
		m,
		"Body",
		Vector3.new(w, h, d),
		cf * CFrame.new(0, h / 2, d / 2),
		color,
		Enum.Material.Concrete
	)
	box(
		m,
		"Roof",
		Vector3.new(w + 1, 1.2, d + 1),
		cf * CFrame.new(0, h + 0.6, d / 2),
		Color3.fromRGB(60, 63, 75),
		Enum.Material.Metal
	)
	-- window bands on the road side (glass with warm light behind)
	local floors = math.floor((h - 12) / 6)
	for i = 0, floors - 1 do
		Kit.part({
			name = "WindowBand",
			size = Vector3.new(w - 3, 2.6, 0.3),
			cframe = cf * CFrame.new(0, 11 + i * 6, -0.1),
			color = if (i + seed) % 3 == 0
				then Color3.fromRGB(190, 160, 110)
				else Color3.fromRGB(150, 200, 235),
			material = if (i + seed) % 3 == 0 then Enum.Material.Neon else Enum.Material.Glass,
			castShadow = false,
			parent = m,
		})
	end
	-- shop front: glass, awning, doors
	box(
		m,
		"Shopfront",
		Vector3.new(w - 4, 6, 0.3),
		cf * CFrame.new(0, 3.5, -0.1),
		Color3.fromRGB(170, 215, 240),
		Enum.Material.Glass
	).Transparency =
		0.3
	local awningColor = SIGN_COLORS[seed % #SIGN_COLORS + 1]
	box(
		m,
		"Awning",
		Vector3.new(w - 2, 0.5, 4),
		cf * CFrame.new(0, 7.2, -2) * CFrame.Angles(math.rad(-12), 0, 0),
		awningColor,
		Enum.Material.Fabric
	)
	-- neon sign across the facade
	local signColor = SIGN_COLORS[(seed + 2) % #SIGN_COLORS + 1]
	local sign =
		box(m, "NeonSign", Vector3.new(w - 6, 3.4, 0.4), cf * CFrame.new(0, 9.2, -0.5), INK)
	local label =
		Kit.text(sign, { text = SIGNS[seed % #SIGNS + 1], color = signColor, stroke = true })
	label.FontFace = HEAVY
	local edge =
		glow(m, "SignEdge", Vector3.new(w - 5.4, 0.3, 0.5), cf * CFrame.new(0, 11, -0.5), signColor)
	pulse(edge)
	-- rooftop: giant fry box or a water tower
	if seed % 2 == 0 then
		local top = cf * CFrame.new(0, h + 1.2, d / 2)
		box(
			m,
			"FryBox",
			Vector3.new(8, 8, 6),
			top * CFrame.new(0, 4, 0),
			Color3.fromRGB(226, 50, 31)
		)
		for i = -2, 2 do
			box(
				m,
				"Fry",
				Vector3.new(1.2, 8, 1.2),
				top * CFrame.new(i * 1.5, 10, (i % 2) * 1.2 - 0.6) * CFrame.Angles(0, 0, i * 0.08),
				Color3.fromRGB(255, 205, 70)
			)
		end
	else
		local top = cf * CFrame.new(w / 4, h + 1.2, d / 2)
		Kit.cylinder(
			"WaterTank",
			top * CFrame.new(0, 6, 0),
			7,
			6,
			Color3.fromRGB(150, 100, 70),
			Enum.Material.WoodPlanks,
			m
		)
		for i = -1, 1, 2 do
			box(
				m,
				"Leg",
				Vector3.new(0.5, 3, 0.5),
				top * CFrame.new(i * 2.5, 1.5, 0),
				INK,
				Enum.Material.Metal
			)
		end
	end
end

local function billboard(parent: Instance, cf: CFrame, text: string, color: Color3)
	local m = Kit.model("Billboard", parent)
	for side = -1, 1, 2 do
		box(
			m,
			"Leg",
			Vector3.new(1, 16, 1),
			cf * CFrame.new(side * 8, 8, 0),
			Color3.fromRGB(70, 72, 80),
			Enum.Material.Metal
		)
	end
	local board = box(m, "Board", Vector3.new(22, 9, 0.6), cf * CFrame.new(0, 20, 0), color)
	boardText(board, text, Color3.new(1, 1, 1))
	local light = glow(
		m,
		"BoardLight",
		Vector3.new(22, 0.4, 0.8),
		cf * CFrame.new(0, 15.3, -0.4),
		Color3.fromRGB(255, 240, 200)
	)
	pulse(light)
end

local CAR_COLORS = {
	Color3.fromRGB(226, 50, 31),
	Color3.fromRGB(255, 200, 45),
	Color3.fromRGB(60, 140, 230),
	Color3.fromRGB(80, 190, 110),
	Color3.fromRGB(245, 245, 245),
}

local function car(parent: Instance, cf: CFrame, seed: number)
	local m = Kit.model("Car", parent)
	local color = CAR_COLORS[seed % #CAR_COLORS + 1]
	box(m, "Body", Vector3.new(6, 2.4, 12), cf * CFrame.new(0, 1.9, 0), color, Enum.Material.Metal)
	box(
		m,
		"Cabin",
		Vector3.new(5.4, 2.2, 6),
		cf * CFrame.new(0, 4.2, 0.6),
		Color3.fromRGB(170, 215, 240),
		Enum.Material.Glass
	)
	box(
		m,
		"CabinRoof",
		Vector3.new(5.6, 0.4, 6.2),
		cf * CFrame.new(0, 5.4, 0.6),
		color,
		Enum.Material.Metal
	)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			Kit.part({
				name = "Wheel",
				size = Vector3.new(1, 2.4, 2.4),
				cframe = cf * CFrame.new(sx * 3, 1.2, sz * 3.8),
				color = INK,
				material = Enum.Material.Rubber,
				shape = Enum.PartType.Cylinder,
				parent = m,
			})
		end
		glow(
			m,
			"Headlight",
			Vector3.new(1.2, 0.6, 0.2),
			cf * CFrame.new(sx * 2, 2.2, -6.05),
			Color3.fromRGB(255, 245, 210)
		)
		glow(
			m,
			"Taillight",
			Vector3.new(1.2, 0.6, 0.2),
			cf * CFrame.new(sx * 2, 2.2, 6.05),
			Color3.fromRGB(255, 60, 50)
		)
	end
end

local function trafficLight(parent: Instance, position: Vector3)
	local m = Kit.model("TrafficLight", parent)
	box(
		m,
		"Pole",
		Vector3.new(0.6, 10, 0.6),
		CFrame.new(position + Vector3.new(0, 5, 0)),
		INK,
		Enum.Material.Metal
	)
	box(
		m,
		"Head",
		Vector3.new(1.4, 4, 1.4),
		CFrame.new(position + Vector3.new(0, 11, 0)),
		INK,
		Enum.Material.Metal
	)
	for i, color in
		{ Color3.fromRGB(255, 60, 50), Color3.fromRGB(255, 200, 40), Color3.fromRGB(70, 230, 100) }
	do
		local lamp = glow(
			m,
			"Lamp",
			Vector3.new(1.5, 0.9, 1.5),
			CFrame.new(position + Vector3.new(0, 12.3 - i * 1.2, 0)),
			color
		)
		lamp.Transparency = if i == 3 then 0 else 0.6
	end
end

function Biomes.city(parent: Instance, s0: number, s1: number, seed: number)
	local f = Kit.folder("Skyline", parent)
	local crossS = s0 + 150
	-- sidewalks along the road (top 0.15, over the grass)
	for side = -1, 1, 2 do
		local x = side * (HALF_ROAD + 6)
		box(
			f,
			"Sidewalk",
			Vector3.new(9, 0.4, s1 - s0),
			CFrame.new(x, -0.05, -(s0 + s1) / 2),
			Color3.fromRGB(200, 200, 205),
			Enum.Material.Concrete
		)
	end
	-- crossroads: a street across the zone with zebra crossings
	for side = -1, 1, 2 do
		local x0, x1 = HALF_ROAD + 10.5, 140
		box(
			f,
			"CrossStreet",
			Vector3.new(x1 - x0, 0.4, 26),
			CFrame.new(side * (x0 + x1) / 2, -0.05, -crossS),
			Color3.fromRGB(70, 72, 80),
			Enum.Material.Asphalt
		)
		for k = 0, 6 do
			Kit.part({
				name = "Zebra",
				size = Vector3.new(6, 0.05, 2),
				cframe = CFrame.new(side * (HALF_ROAD + 6), 0.18, -(crossS - 9 + k * 3)),
				color = Color3.new(1, 1, 1),
				collide = false,
				parent = f,
			})
		end
	end
	for k = 0, 8 do
		Kit.part({
			name = "Zebra",
			size = Vector3.new(3, 0.05, 6),
			cframe = CFrame.new(-HALF_ROAD + 3 + k * 5, 0.125, -(crossS - 16)),
			color = Color3.new(1, 1, 1),
			collide = false,
			parent = f,
		})
	end
	for _, sx in { -1, 1 } do
		for _, ds in { -16, 16 } do
			trafficLight(f, Layout.point(crossS + ds, sx * (HALF_ROAD + 3)))
		end
	end
	-- parked and waiting cars on the cross street (outside the meadow)
	for i, spec in { { -80, 1 }, { -120, 1 }, { 95, -1 }, { 128, 1 }, { -130, -1 } } do
		local p = Layout.point(crossS + spec[2] * 6, spec[1])
		car(f, CFrame.lookAt(p, p + Vector3.new(spec[2], 0, 0)), seed + i)
	end
	-- towers on both sides, facing the road, leaving the crossroads open
	local index = 0
	for side = -1, 1, 2 do
		local s = s0 + 20
		while s < s1 - 25 do
			if math.abs(s - crossS) > 26 then
				index += 1
				local x = side * 76
				tower(f, facingRoad(s, x), seed + index)
				Road.reserve(Layout.point(s, x + side * 14), 22)
			end
			s += 36
		end
	end
	-- billboards in the second row, above the meadow line
	billboard(f, facingRoad(s0 + 60, -66), "PAPA FRITA COLA", Color3.fromRGB(226, 50, 31))
	billboard(f, facingRoad(s0 + 240, 66), "EAT MORE FRIES!", Color3.fromRGB(60, 140, 230))
	-- the Fry City landmark: a diner crowned by a giant fry box, at the crossroads
	local diner = Kit.model("FryDiner", f)
	local dcf = facingRoad(crossS, 150)
	box(
		diner,
		"Body",
		Vector3.new(30, 12, 20),
		dcf * CFrame.new(0, 6, 10),
		Color3.fromRGB(250, 240, 220),
		Enum.Material.Plaster
	)
	glow(
		diner,
		"Stripe",
		Vector3.new(30.4, 1, 20.4),
		dcf * CFrame.new(0, 10, 10),
		Color3.fromRGB(226, 50, 31)
	)
	local sign = box(diner, "Sign", Vector3.new(24, 4, 0.4), dcf * CFrame.new(0, 14.5, -0.2), INK)
	boardText(sign, "PAPA FRITA DINER", Color3.fromRGB(255, 205, 60))
	box(
		diner,
		"GiantBox",
		Vector3.new(14, 12, 10),
		dcf * CFrame.new(0, 18, 12),
		Color3.fromRGB(226, 50, 31)
	)
	for i = -3, 3 do
		box(
			diner,
			"GiantFry",
			Vector3.new(1.8, 14, 1.8),
			dcf * CFrame.new(i * 1.9, 28, 12 + (i % 2) * 2 - 1) * CFrame.Angles(0, 0, i * 0.06),
			Color3.fromRGB(255, 205, 70)
		)
	end
	Road.reserve(Layout.point(crossS, 160), 24)
	for k = 0, 4 do
		Landmarks.lamp(
			f,
			Layout.point(s0 + 30 + k * 60, (if k % 2 == 0 then 1 else -1) * (HALF_ROAD + 10))
		)
	end
end

---------------------------------------------------------------------------
-- Lava Empire: factories, lava pipes, giant Papa statues

local function factory(parent: Instance, cf: CFrame, seed: number)
	local m = Kit.model("Factory", parent)
	local dark = Color3.fromRGB(55, 50, 55)
	local w, d, h = 34, 26, 22
	box(
		m,
		"Hall",
		Vector3.new(w, h, d),
		cf * CFrame.new(0, h / 2, d / 2),
		dark,
		Enum.Material.CorrodedMetal
	)
	-- sawtooth roof
	for i = 0, 3 do
		Kit.wedge({
			name = "Sawtooth",
			size = Vector3.new(w, 5, d / 4),
			cframe = cf * CFrame.new(0, h + 2.5, d / 8 + i * d / 4),
			color = Color3.fromRGB(80, 70, 70),
			material = Enum.Material.Metal,
			parent = m,
		})
	end
	-- glowing windows and a hot doorway
	for i = -2, 2 do
		glow(
			m,
			"FurnaceWindow",
			Vector3.new(4, 3, 0.3),
			cf * CFrame.new(i * 6, 14, -0.1),
			Color3.fromRGB(255, 120, 40)
		)
	end
	local door = glow(
		m,
		"Furnace",
		Vector3.new(10, 9, 0.3),
		cf * CFrame.new(0, 4.5, -0.1),
		Color3.fromRGB(255, 90, 20)
	)
	pulse(door)
	local sign = box(m, "Sign", Vector3.new(20, 3, 0.4), cf * CFrame.new(0, 19, -0.4), INK)
	boardText(
		sign,
		if seed % 2 == 0 then "LAVA FRY WORKS" else "MAGMA CHIPS CO.",
		Color3.fromRGB(255, 150, 50)
	)
	-- chimneys with smoke
	for i = -1, 1, 2 do
		local chimney = Kit.cylinder(
			"Chimney",
			cf * CFrame.new(i * 10, h + 10, d - 6),
			4,
			20,
			Color3.fromRGB(90, 60, 55),
			Enum.Material.Brick,
			m
		)
		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(60, 50, 50)
		smoke.Size = 6
		smoke.RiseVelocity = 8
		smoke.Opacity = 0.2
		smoke.Parent = chimney
	end
	-- cog wheel on the side, turning
	local gear = Kit.model("Gear", m)
	local gearCf = cf * CFrame.new(w / 2 + 0.6, 12, d / 2) * CFrame.Angles(0, math.pi / 2, 0)
	Kit.part({
		name = "GearDisc",
		size = Vector3.new(1, 10, 10),
		cframe = gearCf * CFrame.Angles(0, math.pi / 2, 0),
		color = Color3.fromRGB(150, 120, 80),
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		parent = gear,
	})
	for i = 0, 5 do
		box(
			gear,
			"Tooth",
			Vector3.new(1.6, 2, 0.8),
			gearCf * CFrame.Angles(0, 0, i * math.pi / 3) * CFrame.new(0, 5.6, 0),
			Color3.fromRGB(150, 120, 80),
			Enum.Material.Metal
		)
	end
	spin(gear, gearCf, 0.6, Vector3.new(0, 0, 1))
	-- lava pipe from the factory to the road side
	local pipeStart = (cf * CFrame.new(-w / 2 + 4, 8, -0.5)).Position
	local pipeEnd = (cf * CFrame.new(-w / 2 + 4, 8, -14)).Position
	local pipe = Kit.beam("LavaPipe", pipeStart, pipeEnd, 2.4, Color3.fromRGB(80, 70, 70), m)
	pipe.Material = Enum.Material.Metal
	glow(
		m,
		"LavaFlowPipe",
		Vector3.new(1, 1, (pipeEnd - pipeStart).Magnitude),
		CFrame.lookAt((pipeStart + pipeEnd) / 2, pipeEnd) + Vector3.new(0, 1.3, 0),
		Color3.fromRGB(255, 110, 30)
	)
end

function Biomes.lava(parent: Instance, s0: number, _s1: number, seed: number)
	local f = Kit.folder("Industry", parent)
	for i, spec in { { s0 + 60, -1 }, { s0 + 140, 1 }, { s0 + 230, -1 } } do
		local x = spec[2] * 92
		factory(f, facingRoad(spec[1], x), seed + i)
		Road.reserve(Layout.point(spec[1], x + spec[2] * 14), 30)
	end
	-- giant Papa statues guarding the road (gold and obsidian)
	for i, spec in
		{
			{ s = s0 + 100, side = 1, id = "FirePotato" },
			{ s = s0 + 190, side = -1, id = "KingPotato" },
			{ s = s0 + 270, side = 1, id = "MegaPapa" },
		}
	do
		local p = Layout.point(spec.s, spec.side * 74)
		papaStatue(
			f,
			CFrame.lookAt(p, Layout.point(spec.s, 0)),
			spec.id,
			5,
			if i % 2 == 0 then Color3.fromRGB(255, 190, 40) else Color3.fromRGB(40, 32, 38),
			if i % 2 == 0 then Enum.Material.Metal else Enum.Material.Basalt
		)
		Road.reserve(p, 14)
	end
	-- lava river under the road (a bridge with railings)
	local riverS = s0 + 165
	for side = -1, 1, 2 do
		local x0, x1 = HALF_ROAD + 1.2, HALF
		local river = Kit.part({
			name = "LavaRiver",
			size = Vector3.new(x1 - x0, 0.3, 14),
			cframe = CFrame.new(side * (x0 + x1) / 2, -0.15, -riverS),
			color = Color3.fromRGB(255, 100, 20),
			material = Enum.Material.Neon,
			collide = false,
			castShadow = false,
			parent = f,
		})
		river.CanQuery = false
		box(
			f,
			"BridgeRail",
			Vector3.new(0.8, 2.6, 18),
			CFrame.new(side * (HALF_ROAD + 0.4), 1.3, -riverS),
			Color3.fromRGB(60, 55, 60),
			Enum.Material.Metal
		)
	end
end

---------------------------------------------------------------------------
-- Transitions

-- Ice tunnel at the start of the Frozen zone.
function Biomes.iceTunnel(parent: Instance, s0: number)
	local f = Kit.folder("IceTunnel", parent)
	local length = 44
	local mid = s0 + 8 + length / 2
	local ice = Color3.fromRGB(180, 225, 255)
	for side = -1, 1, 2 do
		local x = side * (HALF_ROAD + 7)
		box(
			f,
			"IceWall",
			Vector3.new(6, 18, length),
			CFrame.new(x, 9, -mid),
			ice,
			Enum.Material.Glacier
		)
		for k = 0, 4 do
			local spike = Kit.part({
				name = "Crystal",
				size = Vector3.new(2, 7, 2),
				cframe = CFrame.new(x + side * 2, 21, -(s0 + 12 + k * 9))
					* CFrame.Angles(0, 0.7, side * 0.25),
				color = Color3.fromRGB(120, 220, 255),
				material = Enum.Material.Neon,
				castShadow = false,
				parent = f,
			})
			spike.Transparency = 0.25
		end
	end
	local roof = box(
		f,
		"IceRoof",
		Vector3.new(Layout.ROAD_WIDTH + 16, 2, length),
		CFrame.new(0, 19, -mid),
		Color3.fromRGB(200, 235, 255),
		Enum.Material.Glass
	)
	roof.Transparency = 0.35
	roof.CanQuery = false
	-- icicles hanging from the roof
	for k = 0, 9 do
		Kit.part({
			name = "Icicle",
			size = Vector3.new(0.8, 3, 0.8),
			cframe = CFrame.new(if k % 2 == 0 then -12 else 12, 16.5, -(s0 + 12 + k * 4)),
			color = Color3.fromRGB(220, 245, 255),
			material = Enum.Material.Ice,
			collide = false,
			parent = f,
		})
	end
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(140, 210, 255)
	light.Range = 40
	light.Brightness = 1.2
	light.Parent = roof
end

-- Canyon gate at the start of the Desert: red rock walls and a natural rock bridge.
function Biomes.canyonGate(parent: Instance, s0: number)
	local f = Kit.folder("CanyonGate", parent)
	local red = Color3.fromRGB(190, 95, 60)
	local random = Random.new(9)
	for side = -1, 1, 2 do
		for k = 0, 3 do
			local h = random:NextNumber(26, 40)
			local w = random:NextNumber(14, 22)
			box(
				f,
				"CanyonRock",
				Vector3.new(w, h, 16),
				CFrame.new(side * (HALF_ROAD + 4 + w / 2), h / 2, -(s0 + 14 + k * 13))
					* CFrame.Angles(0, random:NextNumber(-0.15, 0.15), 0),
				red:Lerp(Color3.fromRGB(230, 150, 90), k / 4),
				Enum.Material.Sandstone
			)
		end
	end
	box(
		f,
		"RockBridge",
		Vector3.new(Layout.ROAD_WIDTH + 20, 7, 14),
		CFrame.new(0, 30, -(s0 + 32)),
		red,
		Enum.Material.Sandstone
	)
end

return Biomes
