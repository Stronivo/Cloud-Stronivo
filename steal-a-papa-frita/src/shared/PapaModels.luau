--!strict
-- Builds a Papa Frita character from Parts (PLACEHOLDER art: block-cartoon style until
-- real MeshParts are modelled in Blender and uploaded).
--
-- The model's PrimaryPart "Root" (the carton) is the only anchored part; everything
-- else is welded to it, so moving the Root moves the whole character with a single
-- replicated CFrame. Root's CFrame is the character centre; feet sit at
-- Root - FOOT_OFFSET * scale.

local Papas = require(script.Parent.Config.Papas)
local Format = require(script.Parent.Format)
local Rarity = require(script.Parent.Rarity)

type PapaDef = Papas.PapaDef

export type BuildOptions = {
	scale: number?,
	golden: boolean?,
	effects: boolean?, -- rarity particles/lights (default true)
}

local PapaModels = {}

PapaModels.HEIGHT = 6.2
PapaModels.FOOT_OFFSET = 2.4

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.fromRGB(25, 20, 20)
local GLOVE = Color3.fromRGB(250, 250, 250)
local SHOE = Color3.fromRGB(60, 40, 30)
local MOUTH = Color3.fromRGB(120, 20, 20)
local GOLD = Color3.fromRGB(255, 200, 40)

type Ctx = {
	model: Model,
	root: Part,
	s: number,
	def: PapaDef,
	add: (
		name: string,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: Enum.Material?,
		shape: Enum.PartType?
	) -> Part,
}

-- Fixed fry layout (x, z, height, tilt) so every papa looks consistent.
local FRIES = {
	{ -0.95, -0.35, 2.4, -0.18 },
	{ -0.45, 0.25, 2.9, -0.06 },
	{ 0.05, -0.3, 3.1, 0.04 },
	{ 0.55, 0.3, 2.7, 0.12 },
	{ 1.0, -0.25, 2.3, 0.2 },
	{ -0.2, 0.45, 2.5, -0.1 },
	{ 0.3, -0.5, 2.6, 0.08 },
	{ -0.7, 0.05, 2.2, -0.14 },
}

local FACE_Z = -1.02 -- carton front face (local -Z is the front)

local function buildFace(ctx: Ctx)
	local face = ctx.def.face
	local eyeY = 0.35
	local pupilColor = if face == "evil" then Color3.fromRGB(230, 20, 20) else BLACK
	local pupilSize = if face == "scared" then 0.22 else 0.42

	for side = -1, 1, 2 do
		local closed = (face == "sleepy" or face == "calm") or (face == "wink" and side == 1)
		if closed then
			ctx.add(
				"EyeClosed",
				Vector3.new(0.75, 0.14, 0.1),
				CFrame.new(side * 0.6, eyeY, FACE_Z - 0.05),
				BLACK
			)
		else
			ctx.add(
				"Eye",
				Vector3.new(0.95, 0.95, 0.95),
				CFrame.new(side * 0.6, eyeY, FACE_Z),
				WHITE,
				nil,
				Enum.PartType.Ball
			)
			ctx.add(
				"Pupil",
				Vector3.new(pupilSize, pupilSize, pupilSize),
				CFrame.new(side * 0.6, eyeY - 0.05, FACE_Z - 0.4),
				pupilColor,
				if face == "evil" then Enum.Material.Neon else nil,
				Enum.PartType.Ball
			)
		end
		if face == "angry" or face == "evil" then
			ctx.add(
				"Brow",
				Vector3.new(0.8, 0.16, 0.1),
				CFrame.new(side * 0.6, eyeY + 0.62, FACE_Z - 0.1) * CFrame.Angles(0, 0, side * 0.35),
				BLACK
			)
		elseif face == "sad" then
			ctx.add(
				"Brow",
				Vector3.new(0.7, 0.14, 0.1),
				CFrame.new(side * 0.6, eyeY + 0.62, FACE_Z - 0.1)
					* CFrame.Angles(0, 0, -side * 0.35),
				BLACK
			)
		end
	end

	-- Mouth
	if face == "happy" or face == "wink" or face == "cool" or face == "evil" then
		ctx.add("Mouth", Vector3.new(1.1, 0.35, 0.1), CFrame.new(0, -0.45, FACE_Z - 0.05), MOUTH)
		ctx.add(
			"Tongue",
			Vector3.new(0.5, 0.15, 0.1),
			CFrame.new(0, -0.55, FACE_Z - 0.08),
			Color3.fromRGB(240, 110, 110)
		)
	elseif face == "sad" or face == "scared" then
		ctx.add("Mouth", Vector3.new(0.6, 0.45, 0.1), CFrame.new(0, -0.5, FACE_Z - 0.05), MOUTH)
	elseif face == "sleepy" then
		ctx.add("Mouth", Vector3.new(0.35, 0.35, 0.1), CFrame.new(0.2, -0.5, FACE_Z - 0.05), MOUTH)
	else
		ctx.add("Mouth", Vector3.new(0.7, 0.14, 0.1), CFrame.new(0, -0.45, FACE_Z - 0.05), MOUTH)
	end
end

local function buildBody(ctx: Ctx)
	-- Fries on top of the carton
	for i, fry in FRIES do
		local height = fry[3]
		ctx.add(
			"Fry" .. i,
			Vector3.new(0.42, height, 0.42),
			CFrame.new(fry[1], 1.3 + height / 2 - 0.6, fry[2])
				* CFrame.Angles(fry[2] * 0.2, 0, fry[4]),
			ctx.def.fry,
			Enum.Material.SmoothPlastic
		)
	end
	-- Carton rim
	ctx.add(
		"Rim",
		Vector3.new(3.15, 0.25, 2.15),
		CFrame.new(0, 1.25, 0),
		ctx.def.box:Lerp(WHITE, 0.25)
	)

	-- Arms + gloves
	for side = -1, 1, 2 do
		ctx.add(
			"Arm",
			Vector3.new(0.25, 1.2, 0.25),
			CFrame.new(side * 1.75, -0.1, 0) * CFrame.Angles(0, 0, side * 0.6),
			BLACK
		)
		ctx.add(
			"Glove",
			Vector3.new(0.75, 0.75, 0.75),
			CFrame.new(side * 2.15, -0.5, 0),
			GLOVE,
			nil,
			Enum.PartType.Ball
		)
		ctx.add("Leg", Vector3.new(0.25, 0.9, 0.25), CFrame.new(side * 0.6, -1.75, 0), BLACK)
		ctx.add("Shoe", Vector3.new(0.75, 0.4, 1.1), CFrame.new(side * 0.6, -2.2, -0.15), SHOE)
	end
end

-- Accessory builders, keyed by the acc strings in Config/Papas.
local ACCESSORIES: { [string]: (Ctx) -> () } = {}

ACCESSORIES.pixelglasses = function(ctx: Ctx)
	ctx.add("Glasses", Vector3.new(2.2, 0.45, 0.12), CFrame.new(0, 0.4, FACE_Z - 0.5), BLACK)
end
ACCESSORIES.sunglasses = function(ctx: Ctx)
	for side = -1, 1, 2 do
		ctx.add(
			"Lens",
			Vector3.new(0.9, 0.6, 0.12),
			CFrame.new(side * 0.6, 0.4, FACE_Z - 0.5),
			BLACK,
			Enum.Material.Glass
		)
	end
	ctx.add("Bridge", Vector3.new(0.4, 0.12, 0.12), CFrame.new(0, 0.55, FACE_Z - 0.5), BLACK)
end
ACCESSORIES.goggles = function(ctx: Ctx)
	ctx.add("Strap", Vector3.new(3.2, 0.3, 2.2), CFrame.new(0, 0.45, 0), Color3.fromRGB(70, 70, 80))
	for side = -1, 1, 2 do
		ctx.add(
			"Goggle",
			Vector3.new(0.9, 0.9, 0.3),
			CFrame.new(side * 0.6, 0.4, FACE_Z - 0.5),
			Color3.fromRGB(120, 200, 255),
			Enum.Material.Glass
		)
	end
end
ACCESSORIES.visor = function(ctx: Ctx)
	ctx.add(
		"Visor",
		Vector3.new(2.6, 0.5, 0.15),
		CFrame.new(0, 0.4, FACE_Z - 0.55),
		Color3.fromRGB(0, 230, 255),
		Enum.Material.Neon
	)
end
ACCESSORIES.monocle = function(ctx: Ctx)
	ctx.add(
		"Monocle",
		Vector3.new(0.1, 0.9, 0.9),
		CFrame.new(0.6, 0.35, FACE_Z - 0.55) * CFrame.Angles(0, math.pi / 2, 0),
		GOLD,
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
end
ACCESSORIES.mustache = function(ctx: Ctx)
	for side = -1, 1, 2 do
		ctx.add(
			"Mustache",
			Vector3.new(0.7, 0.22, 0.15),
			CFrame.new(side * 0.35, -0.2, FACE_Z - 0.12) * CFrame.Angles(0, 0, side * -0.25),
			BLACK
		)
	end
end
ACCESSORIES.salt = function(ctx: Ctx)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(WHITE)
	emitter.Size = NumberSequence.new(0.12 * ctx.s)
	emitter.Rate = 6
	emitter.Lifetime = NumberRange.new(0.8, 1.2)
	emitter.Speed = NumberRange.new(1, 2)
	emitter.SpreadAngle = Vector2.new(40, 40)
	emitter.Acceleration = Vector3.new(0, -10, 0)
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(0, 3.5, 0) * ctx.s
	attachment.Parent = ctx.root
	emitter.Parent = attachment
end
ACCESSORIES.ketchup = function(ctx: Ctx)
	ctx.add(
		"Splat",
		Vector3.new(1.4, 0.3, 1.0),
		CFrame.new(0.3, 2.6, 0),
		Color3.fromRGB(200, 20, 20),
		Enum.Material.Glass
	)
	ctx.add(
		"Drip",
		Vector3.new(0.35, 0.9, 0.35),
		CFrame.new(0.75, 2.2, -0.3),
		Color3.fromRGB(200, 20, 20),
		Enum.Material.Glass
	)
end
ACCESSORIES.cap = function(ctx: Ctx)
	ctx.add(
		"CapTop",
		Vector3.new(2.8, 0.9, 2.2),
		CFrame.new(0, 3.9, 0),
		Color3.fromRGB(47, 120, 255)
	)
	ctx.add(
		"CapBrim",
		Vector3.new(2.2, 0.15, 1.4),
		CFrame.new(0, 3.5, -1.4),
		Color3.fromRGB(47, 120, 255)
	)
end
ACCESSORIES.nightcap = function(ctx: Ctx)
	ctx.add(
		"Nightcap",
		Vector3.new(2.6, 1.6, 2.2),
		CFrame.new(0, 4.0, 0) * CFrame.Angles(0, 0, 0.3),
		Color3.fromRGB(110, 140, 255),
		Enum.Material.Fabric
	)
	ctx.add(
		"Pompom",
		Vector3.new(0.7, 0.7, 0.7),
		CFrame.new(1.2, 4.6, 0),
		WHITE,
		Enum.Material.Fabric,
		Enum.PartType.Ball
	)
end
ACCESSORIES.tears = function(ctx: Ctx)
	for side = -1, 1, 2 do
		ctx.add(
			"Tear",
			Vector3.new(0.3, 0.9, 0.12),
			CFrame.new(side * 0.75, -0.3, FACE_Z - 0.2),
			Color3.fromRGB(110, 190, 255),
			Enum.Material.Glass
		)
	end
end
ACCESSORIES.bandage = function(ctx: Ctx)
	for i = -1, 1 do
		ctx.add(
			"Bandage",
			Vector3.new(3.2, 0.35, 2.2),
			CFrame.new(0, i * 0.7, 0) * CFrame.Angles(0, 0, i * 0.12),
			Color3.fromRGB(235, 225, 200),
			Enum.Material.Fabric
		)
	end
end
ACCESSORIES.banana = function(ctx: Ctx)
	ctx.add(
		"Peel",
		Vector3.new(3.3, 1.4, 2.3),
		CFrame.new(0, -0.6, 0),
		Color3.fromRGB(255, 225, 60)
	)
	for side = -1, 1, 2 do
		ctx.add(
			"PeelFlap",
			Vector3.new(0.8, 1.6, 0.3),
			CFrame.new(side * 1.5, 0.6, -1.1) * CFrame.Angles(0.4, 0, side * 0.5),
			Color3.fromRGB(255, 225, 60)
		)
	end
end
ACCESSORIES.ice = function(ctx: Ctx)
	ctx.add(
		"IceShell",
		Vector3.new(3.5, 2.9, 2.5),
		CFrame.new(0, 0, 0),
		Color3.fromRGB(190, 235, 255),
		Enum.Material.Ice
	).Transparency =
		0.6
	ctx.add(
		"Icicle",
		Vector3.new(0.4, 1.0, 0.4),
		CFrame.new(-1.2, -1.5, -1.1),
		Color3.fromRGB(190, 235, 255),
		Enum.Material.Ice
	)
end
ACCESSORIES.headphones = function(ctx: Ctx)
	ctx.add("Band", Vector3.new(3.6, 0.3, 0.4), CFrame.new(0, 4.0, 0), BLACK)
	for side = -1, 1, 2 do
		ctx.add(
			"EarCup",
			Vector3.new(0.6, 1.2, 1.2),
			CFrame.new(side * 1.8, 3.0, 0),
			Color3.fromRGB(255, 70, 70),
			nil,
			Enum.PartType.Cylinder
		)
	end
end
ACCESSORIES.notes = function(ctx: Ctx)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 220, 80))
	emitter.Size = NumberSequence.new(0.5 * ctx.s)
	emitter.Rate = 3
	emitter.Lifetime = NumberRange.new(1.5)
	emitter.Speed = NumberRange.new(1.5)
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(0, 4.5, 0) * ctx.s
	attachment.Parent = ctx.root
	emitter.Parent = attachment
end
ACCESSORIES.muscles = function(ctx: Ctx)
	for side = -1, 1, 2 do
		ctx.add(
			"Bicep",
			Vector3.new(1.0, 1.0, 1.0),
			CFrame.new(side * 1.95, 0.25, 0),
			ctx.def.box:Lerp(BLACK, 0.2),
			nil,
			Enum.PartType.Ball
		)
	end
end
ACCESSORIES.headband = function(ctx: Ctx)
	ctx.add(
		"Headband",
		Vector3.new(3.25, 0.45, 2.25),
		CFrame.new(0, 0.95, 0),
		Color3.fromRGB(30, 30, 35),
		Enum.Material.Fabric
	)
	ctx.add(
		"BandTail",
		Vector3.new(0.3, 0.3, 1.6),
		CFrame.new(0.8, 0.95, 1.6) * CFrame.Angles(0.4, 0, 0),
		Color3.fromRGB(30, 30, 35),
		Enum.Material.Fabric
	)
end
ACCESSORIES.sombrero = function(ctx: Ctx)
	ctx.add(
		"SombreroBrim",
		Vector3.new(0.25, 5.5, 5.5),
		CFrame.new(0, 3.7, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(230, 190, 90),
		Enum.Material.Fabric,
		Enum.PartType.Cylinder
	)
	ctx.add(
		"SombreroTop",
		Vector3.new(1.4, 2.2, 2.2),
		CFrame.new(0, 4.4, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(230, 190, 90),
		Enum.Material.Fabric,
		Enum.PartType.Cylinder
	)
end
ACCESSORIES.maracas = function(ctx: Ctx)
	for side = -1, 1, 2 do
		ctx.add(
			"Maraca",
			Vector3.new(0.8, 0.8, 0.8),
			CFrame.new(side * 2.2, 0.3, -0.3),
			Color3.fromRGB(255, 80, 80),
			nil,
			Enum.PartType.Ball
		)
	end
end
ACCESSORIES.tophat = function(ctx: Ctx)
	ctx.add(
		"HatBrim",
		Vector3.new(0.2, 3.0, 3.0),
		CFrame.new(0, 3.6, 0) * CFrame.Angles(0, 0, math.pi / 2),
		BLACK,
		nil,
		Enum.PartType.Cylinder
	)
	ctx.add(
		"HatTop",
		Vector3.new(2.0, 2.0, 2.0),
		CFrame.new(0, 4.6, 0) * CFrame.Angles(0, 0, math.pi / 2),
		BLACK,
		nil,
		Enum.PartType.Cylinder
	)
	ctx.add(
		"HatBand",
		Vector3.new(0.4, 2.05, 2.05),
		CFrame.new(0, 3.9, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(200, 30, 30),
		nil,
		Enum.PartType.Cylinder
	)
end
ACCESSORIES.crown = function(ctx: Ctx)
	ctx.add(
		"CrownBand",
		Vector3.new(0.7, 2.2, 2.2),
		CFrame.new(0, 3.9, 0) * CFrame.Angles(0, 0, math.pi / 2),
		GOLD,
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		ctx.add(
			"CrownSpike",
			Vector3.new(0.35, 0.8, 0.35),
			CFrame.new(math.cos(a) * 1.0, 4.5, math.sin(a) * 1.0),
			GOLD,
			Enum.Material.Metal
		)
	end
	ctx.add(
		"Gem",
		Vector3.new(0.4, 0.4, 0.4),
		CFrame.new(0, 3.9, -1.1),
		Color3.fromRGB(255, 40, 80),
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
end
ACCESSORIES.cape = function(ctx: Ctx)
	ctx.add(
		"Cape",
		Vector3.new(3.2, 3.6, 0.15),
		CFrame.new(0, -0.4, 1.2) * CFrame.Angles(-0.15, 0, 0),
		Color3.fromRGB(180, 20, 40),
		Enum.Material.Fabric
	)
end
ACCESSORIES.horns = function(ctx: Ctx)
	for side = -1, 1, 2 do
		ctx.add(
			"Horn",
			Vector3.new(0.4, 1.3, 0.4),
			CFrame.new(side * 1.2, 1.9, -0.6) * CFrame.Angles(0, 0, side * -0.4),
			Color3.fromRGB(120, 10, 10)
		)
	end
end
ACCESSORIES.trident = function(ctx: Ctx)
	ctx.add(
		"TridentPole",
		Vector3.new(0.2, 4.5, 0.2),
		CFrame.new(2.3, 0.6, -0.2),
		Color3.fromRGB(60, 60, 60),
		Enum.Material.Metal
	)
	for i = -1, 1 do
		ctx.add(
			"TridentTine",
			Vector3.new(0.15, 0.8, 0.15),
			CFrame.new(2.3 + i * 0.3, 3.1, -0.2),
			Color3.fromRGB(60, 60, 60),
			Enum.Material.Metal
		)
	end
end
ACCESSORIES.propeller = function(ctx: Ctx)
	ctx.add(
		"PropCap",
		Vector3.new(2.4, 0.6, 2.0),
		CFrame.new(0, 3.8, 0),
		Color3.fromRGB(255, 80, 80)
	)
	ctx.add("PropStick", Vector3.new(0.15, 0.6, 0.15), CFrame.new(0, 4.4, 0), BLACK)
	ctx.add(
		"PropBlade",
		Vector3.new(2.6, 0.1, 0.4),
		CFrame.new(0, 4.7, 0),
		Color3.fromRGB(80, 160, 255)
	).Name =
		"Spin"
end
ACCESSORIES.ufo = function(ctx: Ctx)
	ctx.add(
		"UfoDisc",
		Vector3.new(0.4, 4.0, 4.0),
		CFrame.new(0, 4.6, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(170, 170, 190),
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
	ctx.add(
		"UfoDome",
		Vector3.new(1.8, 1.8, 1.8),
		CFrame.new(0, 5.0, 0),
		Color3.fromRGB(140, 255, 140),
		Enum.Material.Glass,
		Enum.PartType.Ball
	)
	for side = -1, 1, 2 do
		ctx.add(
			"Antenna",
			Vector3.new(0.15, 1.0, 0.15),
			CFrame.new(side * 0.5, 1.9, -0.6),
			Color3.fromRGB(110, 220, 90)
		)
		ctx.add(
			"AntennaTip",
			Vector3.new(0.35, 0.35, 0.35),
			CFrame.new(side * 0.5, 2.45, -0.6),
			Color3.fromRGB(180, 255, 120),
			Enum.Material.Neon,
			Enum.PartType.Ball
		)
	end
end
ACCESSORIES.rocket = function(ctx: Ctx)
	ctx.add(
		"Jetpack",
		Vector3.new(1.8, 2.0, 0.9),
		CFrame.new(0, 0, 1.45),
		Color3.fromRGB(200, 200, 210),
		Enum.Material.Metal
	)
	local flame = ctx.add(
		"Flame",
		Vector3.new(0.6, 0.6, 0.6),
		CFrame.new(0, -1.2, 1.45),
		Color3.fromRGB(255, 140, 30),
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	local fire = Instance.new("Fire")
	fire.Size = 2 * ctx.s
	fire.Heat = 0
	fire.Parent = flame
end
ACCESSORIES.hologram = function(ctx: Ctx)
	local ring = ctx.add(
		"HoloRing",
		Vector3.new(0.1, 4.2, 4.2),
		CFrame.new(0, -2.3, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(0, 230, 255),
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	ring.Transparency = 0.4
end
ACCESSORIES.fire = function(ctx: Ctx)
	local fire = Instance.new("Fire")
	fire.Size = 4 * ctx.s
	fire.Heat = 6
	fire.Color = Color3.fromRGB(255, 120, 20)
	fire.SecondaryColor = Color3.fromRGB(255, 220, 60)
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(0, 3, 0) * ctx.s
	attachment.Parent = ctx.root
	fire.Parent = attachment
end
ACCESSORIES.lavacracks = function(ctx: Ctx)
	for i = -1, 1 do
		ctx.add(
			"Crack",
			Vector3.new(0.15, 1.6, 0.1),
			CFrame.new(i * 0.9, -0.5, FACE_Z) * CFrame.Angles(0, 0, i * 0.5),
			Color3.fromRGB(255, 120, 20),
			Enum.Material.Neon
		)
	end
end
ACCESSORIES.stars = function(ctx: Ctx)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		ctx.add(
			"Star",
			Vector3.new(0.5, 0.5, 0.5),
			CFrame.new(math.cos(a) * 2.4, 2.5, math.sin(a) * 2.4),
			Color3.fromRGB(255, 240, 150),
			Enum.Material.Neon,
			Enum.PartType.Ball
		).Name =
			"Orbit"
	end
end
ACCESSORIES.galaxyglow = function(ctx: Ctx)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(170, 120, 255)
	light.Range = 10 * ctx.s
	light.Brightness = 2
	light.Parent = ctx.root
end
ACCESSORIES.goldshine = function(ctx: Ctx)
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = GOLD
	sparkles.Parent = ctx.root
end
ACCESSORIES.ghost = function(ctx: Ctx)
	for _, child in ctx.model:GetDescendants() do
		if child:IsA("BasePart") then
			child.Transparency = math.max(child.Transparency, 0.35)
		end
	end
	ctx.add(
		"GhostTail",
		Vector3.new(2.8, 1.2, 1.8),
		CFrame.new(0, -2.0, 0),
		WHITE,
		Enum.Material.Glass
	).Transparency =
		0.5
end

local function addRarityEffects(ctx: Ctx)
	local rarity = ctx.def.rarity
	local info = Rarity.get(rarity)
	local attachment = Instance.new("Attachment")
	attachment.Name = "FxAttachment"
	attachment.Parent = ctx.root

	local function emitter(
		color: ColorSequence,
		rate: number,
		size: number,
		speed: number
	): ParticleEmitter
		local e = Instance.new("ParticleEmitter")
		e.Color = color
		e.Rate = rate
		e.LightEmission = 1
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, size * ctx.s),
			NumberSequenceKeypoint.new(1, 0),
		})
		e.Speed = NumberRange.new(speed * 0.5, speed)
		e.Lifetime = NumberRange.new(0.8, 1.6)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Parent = attachment
		return e
	end

	if rarity == "Uncommon" then
		local ring = ctx.add(
			"RarityRing",
			Vector3.new(0.15, 4.6, 4.6),
			CFrame.new(0, -2.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
			info.color,
			Enum.Material.Neon,
			Enum.PartType.Cylinder
		)
		ring.Transparency = 0.5
	elseif rarity == "Rare" then
		emitter(ColorSequence.new(info.color), 6, 0.3, 2)
	elseif rarity == "Epic" then
		emitter(ColorSequence.new(info.color), 12, 0.5, 1.5)
		local light = Instance.new("PointLight")
		light.Color = info.color
		light.Range = 8 * ctx.s
		light.Parent = ctx.root
	elseif rarity == "Legendary" then
		local rays = emitter(ColorSequence.new(Color3.fromRGB(255, 210, 60)), 8, 0.6, 3)
		rays.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 200, 60)
		light.Range = 10 * ctx.s
		light.Brightness = 1.5
		light.Parent = ctx.root
	elseif rarity == "Mythic" then
		emitter(ColorSequence.new(info.color, Color3.fromRGB(255, 200, 240)), 14, 0.5, 2)
		local light = Instance.new("PointLight")
		light.Color = info.color
		light.Range = 12 * ctx.s
		light.Brightness = 2
		light.Parent = ctx.root
	elseif rarity == "Secret" then
		local rainbow = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 60)),
			ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 180, 40)),
			ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 255, 60)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(60, 255, 120)),
			ColorSequenceKeypoint.new(0.8, Color3.fromRGB(60, 160, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 80, 255)),
		})
		emitter(rainbow, 20, 0.5, 3)
		local light = Instance.new("PointLight")
		light.Color = Color3.new(1, 1, 1)
		light.Range = 12 * ctx.s
		light.Brightness = 2
		light.Parent = ctx.root
	end
end

function PapaModels.build(def: PapaDef, options: BuildOptions?): Model
	local opts: BuildOptions = options or {}
	local s = (opts.scale or 1) * def.scale
	local golden = opts.golden == true

	local model = Instance.new("Model")
	model.Name = def.id
	model:SetAttribute("PapaId", def.id)
	model:SetAttribute("Golden", golden)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- never half-streamed

	local boxColor = if golden then GOLD else def.box

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(3, 2.6, 2) * s
	root.Color = boxColor
	root.Material = if golden then Enum.Material.Foil else Enum.Material.SmoothPlastic
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	root.CFrame = CFrame.identity
	root.Parent = model
	model.PrimaryPart = root

	local function add(
		name: string,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: Enum.Material?,
		shape: Enum.PartType?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		if shape then
			p.Shape = shape
		end
		p.Size = size * s
		p.CFrame = root.CFrame * (offset - offset.Position + offset.Position * s)
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Anchored = false
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = p
		weld.Parent = p
		return p
	end

	local ctx: Ctx = { model = model, root = root, s = s, def = def, add = add }

	buildBody(ctx)
	buildFace(ctx)
	for _, key in def.acc do
		local builder = ACCESSORIES[key]
		if builder then
			builder(ctx)
		else
			warn(`[PapaModels] accesorio desconocido: {key}`)
		end
	end
	if opts.effects ~= false then
		addRarityEffects(ctx)
		if golden then
			local sparkles = Instance.new("Sparkles")
			sparkles.SparkleColor = GOLD
			sparkles.Parent = root
		end
	end

	return model
end

-- Billboard with name, rarity, price and income (used on conveyors).
function PapaModels.addInfoBillboard(
	model: Model,
	def: PapaDef,
	golden: boolean,
	priceText: string,
	incomeText: string
)
	local root = model.PrimaryPart :: BasePart
	local info = Rarity.get(def.rarity)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Info"
	gui.Size = UDim2.fromOffset(200, 90)
	gui.StudsOffsetWorldSpace = Vector3.new(0, (PapaModels.HEIGHT - 1) * def.scale + 1.5, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 80
	gui.LightInfluence = 0
	gui.Parent = root

	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Parent = gui

	local function line(text: string, color: Color3, height: number)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, 0, 0, height)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.TextColor3 = color
		l.Text = text
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = Color3.fromRGB(58, 34, 22)
		stroke.Parent = l
		l.Parent = gui
	end

	line((if golden then "DORADA " else "") .. Format.upper(info.label), info.color, 18)
	line(def.name, Color3.new(1, 1, 1), 24)
	line(incomeText, Color3.fromRGB(120, 255, 120), 20)
	line(priceText, Color3.fromRGB(255, 210, 60), 22)
end

return PapaModels
