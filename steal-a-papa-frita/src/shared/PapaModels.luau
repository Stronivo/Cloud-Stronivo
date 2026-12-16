--!strict
-- Builds a Papa Frita character in the style of the official character sheet: an
-- egg-shaped potato with three green sprouts, big eyes, rosy cheeks, a light-blue
-- belt with a little towel flap, white gloves and green shoes, plus per-character
-- accessories. If a generated 3D model for the character has been loaded into
-- ReplicatedStorage.PapaMeshes (see Systems/MeshService), that model is used instead.
--
-- The model's PrimaryPart "Root" (the body) is the only anchored part; everything
-- else is welded to it, so moving the Root moves the whole character with a single
-- replicated CFrame. Root's CFrame is the body centre; feet sit at
-- Root - FOOT_OFFSET * scale. The character faces local -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

PapaModels.HEIGHT = 5 -- feet to sprout tips at scale 1
PapaModels.FOOT_OFFSET = 2.2 -- body centre above the feet
PapaModels.ROOT_HEIGHT = 3.6 -- body (Root) height at scale 1
PapaModels.MESH_FOLDER = "PapaMeshes"

-- Body radii (half of the Root size) at scale 1
local RX, RY, RZ = 1.4, 1.8, 1.25

local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(35, 25, 25)
local PUPIL = Color3.fromRGB(70, 35, 20)
local BLUSH = Color3.fromRGB(255, 130, 120)
local MOUTH = Color3.fromRGB(120, 25, 35)
local TONGUE = Color3.fromRGB(255, 110, 120)
local BAND = Color3.fromRGB(150, 205, 245)
local SHOE = Color3.fromRGB(110, 210, 70)
local LEAF = Color3.fromRGB(110, 200, 75)
local LEAF_LIGHT = Color3.fromRGB(160, 225, 150)
local STEM = Color3.fromRGB(235, 225, 200)
local GOLD = Color3.fromRGB(255, 200, 45)
local RED = Color3.fromRGB(210, 40, 45)
local FUR = Color3.fromRGB(250, 250, 245)
local PURPLE = Color3.fromRGB(150, 70, 230)

type AddFn = (
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?
) -> Part

type Ctx = {
	model: Model,
	root: Part,
	s: number,
	def: PapaDef,
	golden: boolean,
	add: AddFn,
	-- ellipsoid (sphere-mesh) part, sizes in scale-1 studs
	blob: (
		name: string,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: Enum.Material?
	) -> Part,
	headTop: number, -- where the sprouts start (raised by hats)
	hideMouth: boolean,
	armsDown: boolean,
	armThickness: number,
	eyeColor: Color3,
	pupilColor: Color3,
	pupilMaterial: Enum.Material,
	-- Parts added inside fn go into a sub-model `name` pivoting at `pivot` (scale-1
	-- offset from the body centre); used for the animated arms.
	group: (name: string, pivot: Vector3, fn: () -> ()) -> Model,
}

---------------------------------------------------------------------------
-- Geometry helpers

-- Point on the body surface at (x, y) on the front (-Z) side, `lift` studs out along
-- the surface normal, oriented so local -Z points outward.
local function onFront(x: number, y: number, lift: number?): CFrame
	local k = 1 - (x / RX) ^ 2 - (y / RY) ^ 2
	local z = -RZ * math.sqrt(math.max(k, 0.02))
	local p = Vector3.new(x, y, z)
	local n = Vector3.new(x / (RX * RX), y / (RY * RY), z / (RZ * RZ)).Unit
	return CFrame.lookAt(p + n * (lift or 0), p + n * ((lift or 0) + 1))
end

-- Width of the body (x radius) at height y.
local function widthAt(y: number): number
	return RX * math.sqrt(math.max(1 - (y / RY) ^ 2, 0))
end

---------------------------------------------------------------------------
-- Face

local function buildFace(ctx: Ctx)
	local mood = ctx.def.mood
	local blob = ctx.blob
	-- Eyes
	for side = -1, 1, 2 do
		local x = side * 0.48
		if mood == "sleepy" then
			local lid = blob("EyeClosed", Vector3.new(0.6, 0.14, 0.12), onFront(x, 0.42, 0.04), INK)
			lid.Name = "EyeClosed"
		else
			blob("Eye", Vector3.new(0.74, 0.88, 0.3), onFront(x, 0.5, 0), ctx.eyeColor)
			blob(
				"Pupil",
				Vector3.new(0.44, 0.52, 0.2),
				onFront(x - side * 0.03, 0.44, 0.13),
				ctx.pupilColor,
				ctx.pupilMaterial
			)
			blob(
				"Shine",
				Vector3.new(0.15, 0.15, 0.1),
				onFront(x - side * 0.1, 0.58, 0.22),
				WHITE,
				Enum.Material.Neon
			)
		end
		-- Eyebrows
		local tilt = 0.18
		local y = 1.03
		if mood == "angry" or mood == "evil" then
			tilt = -0.45
			y = 0.98
		elseif mood == "smug" then
			tilt = if side < 0 then 0.05 else 0.35
		elseif mood == "sleepy" then
			tilt = -0.1
			y = 0.78
		end
		ctx.add(
			"Brow",
			Vector3.new(0.52, 0.13, 0.1),
			onFront(x, y, 0.06) * CFrame.Angles(0, 0, -side * tilt),
			INK
		)
		-- Cheeks
		blob("Blush", Vector3.new(0.5, 0.3, 0.08), onFront(side * 0.95, 0.05, 0.01), BLUSH)
	end
	if ctx.hideMouth then
		return
	end
	-- Mouth
	if mood == "sleepy" then
		blob("Mouth", Vector3.new(0.3, 0.3, 0.14), onFront(0, -0.15, 0.02), MOUTH)
	elseif mood == "smug" or mood == "cool" then
		blob("Mouth", Vector3.new(0.85, 0.36, 0.16), onFront(0, -0.12, 0.02), MOUTH)
		ctx.add("Teeth", Vector3.new(0.6, 0.12, 0.08), onFront(0, -0.02, 0.07), WHITE)
	else
		local wide = if mood == "angry" then 0.8 else 0.98
		local tall = if mood == "angry" then 0.42 else 0.62
		blob("Mouth", Vector3.new(wide, tall, 0.18), onFront(0, -0.16, 0.02), MOUTH)
		ctx.add(
			"Teeth",
			Vector3.new(wide * 0.62, 0.15, 0.08),
			onFront(0, -0.16 + tall * 0.32, 0.08),
			WHITE
		)
		if mood ~= "angry" then
			blob("Tongue", Vector3.new(0.5, 0.24, 0.08), onFront(0, -0.34, 0.07), TONGUE)
		end
	end
end

---------------------------------------------------------------------------
-- Body, belt, arms, feet, sprouts

local function buildBody(ctx: Ctx)
	local blob = ctx.blob
	-- Belt with towel flap and navel
	local beltY = -0.55
	local w = widthAt(beltY)
	blob(
		"Belt",
		Vector3.new((w + 0.1) * 2, 0.6, (w * RZ / RX + 0.1) * 2),
		CFrame.new(0, beltY, 0),
		BAND
	)
	ctx.add("Towel", Vector3.new(0.48, 0.75, 0.12), onFront(0.6, -1.0, 0.06), BAND)
	blob(
		"Navel",
		Vector3.new(0.24, 0.16, 0.1),
		onFront(-0.1, -1.15, 0),
		ctx.def.body:Lerp(INK, 0.2)
	)

	-- Arms and gloves (each arm is its own sub-model so the client can wave it)
	for side = -1, 1, 2 do
		local shoulder = Vector3.new(side * (RX - 0.1), 0.15, 0)
		ctx.group(if side < 0 then "ArmL" else "ArmR", shoulder, function()
			local hand = if ctx.armsDown
				then Vector3.new(side * 1.85, -0.95, -0.1)
				else Vector3.new(side * 2.05, 1.25, -0.1)
			local mid = (shoulder + hand) / 2
			local length = (hand - shoulder).Magnitude
			ctx.add(
				"Arm",
				Vector3.new(length, ctx.armThickness, ctx.armThickness),
				CFrame.lookAt(mid, hand) * CFrame.Angles(0, math.pi / 2, 0),
				ctx.def.body,
				ctx.def.material,
				Enum.PartType.Cylinder
			)
			local cuffAt = shoulder:Lerp(hand, 0.82)
			blob(
				"Cuff",
				Vector3.new(0.6, 0.3, 0.6),
				CFrame.lookAt(cuffAt, hand) * CFrame.Angles(math.pi / 2, 0, 0),
				WHITE
			)
			blob("Glove", Vector3.new(0.82, 0.85, 0.72), CFrame.new(hand), WHITE)
			blob(
				"Thumb",
				Vector3.new(0.3, 0.38, 0.3),
				CFrame.new(hand + Vector3.new(-side * 0.32, 0.12, -0.2)),
				WHITE
			)
		end)
	end

	-- Shoes
	for side = -1, 1, 2 do
		blob("Shoe", Vector3.new(0.85, 0.5, 1.05), CFrame.new(side * 0.55, -1.95, -0.12), SHOE)
	end
end

local function buildSprouts(ctx: Ctx)
	local blob = ctx.blob
	local top = ctx.headTop
	local stems = {
		{ angle = 0, length = 0.55, leaf = Vector3.new(0.42, 0.78, 0.26), color = LEAF_LIGHT },
		{ angle = -0.75, length = 0.45, leaf = Vector3.new(0.7, 0.4, 0.26), color = LEAF },
		{ angle = 0.75, length = 0.45, leaf = Vector3.new(0.7, 0.4, 0.26), color = LEAF },
	}
	for i, stem in stems do
		local base = CFrame.new(0, top - 0.1, 0) * CFrame.Angles(0, 0, -stem.angle)
		ctx.add(
			"Stem" .. i,
			Vector3.new(0.1, stem.length, 0.1),
			base * CFrame.new(0, stem.length / 2, 0),
			STEM
		)
		local tip = base * CFrame.new(0, stem.length + stem.leaf.Y * 0.4, 0)
		if stem.angle ~= 0 then
			tip = base
				* CFrame.new(0, stem.length, 0)
				* CFrame.new(math.sign(stem.angle) * stem.leaf.X * 0.38, 0, 0)
		end
		blob("Leaf" .. i, stem.leaf, tip, stem.color)
	end
end

---------------------------------------------------------------------------
-- Accessories, keyed by the acc strings in Config/Papas

-- Fine gold shimmer around a Papa (golden variants, "sparkle" accessory). Replaces the
-- legacy Sparkles object, whose big stars covered the character's face.
local function shimmer(ctx: Ctx, color: Color3)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Shimmer"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35 * ctx.s),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Lifetime = NumberRange.new(0.6, 1)
	e.Rate = 5
	e.Speed = NumberRange.new(0.5, 1)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = ctx.root
end

local ACCESSORIES: { [string]: (Ctx) -> () } = {}

local function hatBase(ctx: Ctx, y: number)
	ctx.headTop = math.max(ctx.headTop, y)
end

ACCESSORIES.tricorn = function(ctx: Ctx)
	ctx.blob(
		"HatBrim",
		Vector3.new(2.9, 0.35, 2.3),
		CFrame.new(0, 1.58, 0) * CFrame.Angles(0.12, 0, 0),
		INK
	)
	ctx.blob("HatCrown", Vector3.new(2.1, 0.95, 1.9), CFrame.new(0, 1.85, 0.05), INK)
	ctx.blob("Skull", Vector3.new(0.42, 0.42, 0.1), CFrame.new(0, 1.82, -0.98), WHITE)
	ctx.add(
		"HatTrim",
		Vector3.new(2.2, 0.08, 0.08),
		CFrame.new(0, 1.72, -1.05),
		GOLD,
		Enum.Material.Metal
	)
	hatBase(ctx, 2.25)
end
ACCESSORIES.eyepatch = function(ctx: Ctx)
	ctx.blob("Patch", Vector3.new(0.7, 0.75, 0.12), onFront(0.48, 0.5, 0.2), INK)
	ctx.blob(
		"Strap",
		Vector3.new(2.9, 0.1, 2.6),
		CFrame.new(0, 0.82, 0) * CFrame.Angles(0, 0, -0.35),
		INK
	)
end
ACCESSORIES.pacifier = function(ctx: Ctx)
	ctx.hideMouth = true
	ctx.blob(
		"Guard",
		Vector3.new(0.75, 0.55, 0.12),
		onFront(0, -0.18, 0.06),
		Color3.fromRGB(120, 190, 255)
	)
	ctx.blob("Ring", Vector3.new(0.4, 0.4, 0.14), onFront(0, -0.18, 0.18), WHITE)
end
ACCESSORIES.zzz = function(ctx: Ctx)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Zzz"
	gui.Size = UDim2.fromOffset(60, 40)
	gui.StudsOffsetWorldSpace = Vector3.new(1.4, 2.4, 0) * ctx.s
	gui.MaxDistance = 60
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "Zz"
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = Color3.fromRGB(170, 200, 255)
	label.Parent = gui
	gui.Parent = ctx.root
end
ACCESSORIES.ninjamask = function(ctx: Ctx)
	ctx.hideMouth = true
	local w = widthAt(-0.15)
	ctx.blob(
		"Mask",
		Vector3.new((w + 0.08) * 2, 0.85, (w * RZ / RX + 0.08) * 2),
		CFrame.new(0, -0.15, 0),
		INK
	)
	ctx.blob(
		"Headband",
		Vector3.new((widthAt(1.05) + 0.06) * 2, 0.3, (widthAt(1.05) * RZ / RX + 0.06) * 2),
		CFrame.new(0, 1.05, 0),
		INK
	)
	for side = -1, 1, 2 do
		ctx.blob(
			"Tail",
			Vector3.new(0.25, 0.8, 0.1),
			CFrame.new(side * 0.25, 0.7, 1.15) * CFrame.Angles(0.6, 0, side * 0.5),
			INK
		)
	end
end
ACCESSORIES.tophat = function(ctx: Ctx)
	ctx.blob("HatBrim", Vector3.new(2.2, 0.2, 2.0), CFrame.new(0, 1.62, 0), INK)
	ctx.add(
		"HatTop",
		Vector3.new(1.5, 1.4, 1.5),
		CFrame.new(0, 2.35, 0) * CFrame.Angles(0, 0, math.pi / 2),
		INK,
		nil,
		Enum.PartType.Cylinder
	).Size = Vector3.new(
		1.4,
		1.45,
		1.45
	) * ctx.s
	ctx.add(
		"HatBand",
		Vector3.new(0.3, 1.52, 1.52),
		CFrame.new(0, 1.85, 0) * CFrame.Angles(0, 0, math.pi / 2),
		RED,
		nil,
		Enum.PartType.Cylinder
	)
	hatBase(ctx, 3.05)
end
ACCESSORIES.mustache = function(ctx: Ctx)
	for side = -1, 1, 2 do
		ctx.blob(
			"Mustache",
			Vector3.new(0.6, 0.24, 0.16),
			onFront(side * 0.27, 0.16, 0.1) * CFrame.Angles(0, 0, side * 0.25),
			INK
		)
	end
end
ACCESSORIES.cowboyhat = function(ctx: Ctx)
	ctx.blob(
		"HatBrim",
		Vector3.new(3.6, 0.22, 3.0),
		CFrame.new(0, 1.6, 0) * CFrame.Angles(0.1, 0, 0),
		Color3.fromRGB(150, 95, 50)
	)
	ctx.blob(
		"HatCrown",
		Vector3.new(1.8, 1.0, 1.6),
		CFrame.new(0, 2.0, 0.05),
		Color3.fromRGB(135, 85, 45)
	)
	ctx.add(
		"HatBand",
		Vector3.new(1.85, 0.15, 1.65),
		CFrame.new(0, 1.72, 0.05),
		Color3.fromRGB(80, 50, 30)
	)
	hatBase(ctx, 2.45)
end
ACCESSORIES.bandana = function(ctx: Ctx)
	ctx.blob("Bandana", Vector3.new(1.3, 0.55, 0.2), onFront(0, -0.6, 0.05), RED)
end
ACCESSORIES.heromask = function(ctx: Ctx)
	local w = widthAt(0.5)
	ctx.blob(
		"HeroMask",
		Vector3.new((w + 0.05) * 2, 0.55, (w * RZ / RX + 0.05) * 2),
		CFrame.new(0, 0.5, 0),
		Color3.fromRGB(40, 110, 230)
	)
end
local function cape(ctx: Ctx, color: Color3, fur: boolean)
	ctx.add(
		"Cape",
		Vector3.new(2.7, 3.3, 0.14),
		CFrame.new(0, -0.35, 1.3) * CFrame.Angles(-0.12, 0, 0),
		color,
		Enum.Material.Fabric
	)
	if fur then
		ctx.blob(
			"Collar",
			Vector3.new(3.0, 0.5, 2.6),
			CFrame.new(0, 0.3, 0.15),
			FUR,
			Enum.Material.Fabric
		)
		for i = -2, 2 do
			ctx.blob("Spot", Vector3.new(0.12, 0.16, 0.05), CFrame.new(i * 0.5, 0.35, -1.18), INK)
		end
	else
		ctx.blob(
			"Collar",
			Vector3.new(2.9, 0.35, 2.55),
			CFrame.new(0, 0.3, 0.2),
			color,
			Enum.Material.Fabric
		)
	end
end
ACCESSORIES.cape = function(ctx: Ctx)
	cape(ctx, RED, false)
end
ACCESSORIES.royalcape = function(ctx: Ctx)
	cape(ctx, Color3.fromRGB(190, 25, 40), true)
end
ACCESSORIES.darkcape = function(ctx: Ctx)
	cape(ctx, Color3.fromRGB(60, 20, 90), false)
end
local function crown(ctx: Ctx, color: Color3, material: Enum.Material, small: boolean, gem: Color3)
	local s = if small then 0.7 else 1
	local y = 1.62
	ctx.add(
		"CrownBand",
		Vector3.new(0.45 * s, 1.7 * s, 1.7 * s),
		CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		material,
		Enum.PartType.Cylinder
	)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		local p = Vector3.new(math.sin(a) * 0.72 * s, y + 0.38 * s, -math.cos(a) * 0.72 * s)
		ctx.add("CrownSpike", Vector3.new(0.22, 0.55, 0.22) * s, CFrame.new(p), color, material)
		ctx.blob(
			"CrownBall",
			Vector3.new(0.2, 0.2, 0.2) * s,
			CFrame.new(p + Vector3.new(0, 0.32 * s, 0)),
			color,
			material
		)
	end
	ctx.blob(
		"Gem",
		Vector3.new(0.22, 0.28, 0.1) * s,
		CFrame.new(0, y, -0.86 * s),
		gem,
		Enum.Material.Neon
	)
	hatBase(ctx, y + 0.5 * s)
end
ACCESSORIES.crown = function(ctx: Ctx)
	crown(ctx, GOLD, Enum.Material.Metal, false, RED)
end
ACCESSORIES.smallcrown = function(ctx: Ctx)
	crown(ctx, GOLD, Enum.Material.Metal, true, RED)
end
ACCESSORIES.icecrown = function(ctx: Ctx)
	crown(
		ctx,
		Color3.fromRGB(190, 235, 255),
		Enum.Material.Glass,
		false,
		Color3.fromRGB(80, 180, 255)
	)
end
ACCESSORIES.darkcrown = function(ctx: Ctx)
	crown(ctx, Color3.fromRGB(40, 30, 50), Enum.Material.Metal, false, PURPLE)
end
ACCESSORIES.sparkle = function(ctx: Ctx)
	shimmer(ctx, Color3.fromRGB(255, 240, 180))
end
ACCESSORIES.redbandana = function(ctx: Ctx)
	ctx.blob(
		"Bandana",
		Vector3.new(2.35, 0.95, 2.1),
		CFrame.new(0, 1.45, 0.05),
		RED,
		Enum.Material.Fabric
	)
	ctx.blob(
		"Knot",
		Vector3.new(0.4, 0.35, 0.3),
		CFrame.new(0.6, 1.25, 1.0),
		RED,
		Enum.Material.Fabric
	)
	hatBase(ctx, 1.95)
end
local function shades(ctx: Ctx, color: Color3)
	for side = -1, 1, 2 do
		ctx.blob(
			"Lens",
			Vector3.new(0.82, 0.62, 0.14),
			onFront(side * 0.48, 0.5, 0.2),
			color,
			Enum.Material.Glass
		).Transparency =
			0.05
	end
	ctx.add("Bridge", Vector3.new(0.3, 0.1, 0.1), onFront(0, 0.6, 0.18), color)
end
ACCESSORIES.discoglasses = function(ctx: Ctx)
	shades(ctx, Color3.fromRGB(170, 60, 220))
end
ACCESSORIES.sunglasses = function(ctx: Ctx)
	shades(ctx, INK)
end
ACCESSORIES.discoball = function(ctx: Ctx)
	local ball = ctx.blob(
		"DiscoBall",
		Vector3.new(0.9, 0.9, 0.9),
		CFrame.new(1.5, 2.7, 0),
		Color3.fromRGB(220, 220, 235),
		Enum.Material.Glass
	)
	ball.Reflectance = 0.6
	ctx.add("String", Vector3.new(0.04, 0.7, 0.04), CFrame.new(1.5, 3.5, 0), INK)
end
ACCESSORIES.glowingeyes = function(ctx: Ctx)
	ctx.eyeColor = Color3.fromRGB(200, 120, 255)
	ctx.pupilColor = Color3.fromRGB(255, 230, 255)
	ctx.pupilMaterial = Enum.Material.Neon
end
local function particles(ctx: Ctx, color: Color3, rate: number, texture: string?)
	local attachment = Instance.new("Attachment")
	attachment.Parent = ctx.root
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color)
	e.Rate = rate
	e.LightEmission = 0.7
	e.Transparency = NumberSequence.new(0.3, 1)
	e.Size = NumberSequence.new(0.5 * ctx.s, 0)
	e.Speed = NumberRange.new(1, 2)
	e.Lifetime = NumberRange.new(1, 1.8)
	e.SpreadAngle = Vector2.new(180, 180)
	if texture then
		e.Texture = texture
	end
	e.Parent = attachment
end
ACCESSORIES.aura = function(ctx: Ctx)
	particles(ctx, PURPLE, 10)
end
ACCESSORIES.frost = function(ctx: Ctx)
	particles(
		ctx,
		Color3.fromRGB(200, 240, 255),
		8,
		"rbxasset://textures/particles/sparkles_main.dds"
	)
end
ACCESSORIES.flames = function(ctx: Ctx)
	local holder =
		ctx.add("FlameHolder", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, 1.9, 0), ctx.def.body)
	holder.Transparency = 1
	local fire = Instance.new("Fire")
	fire.Size = 4 * ctx.s
	fire.Heat = 6
	fire.Color = Color3.fromRGB(255, 140, 30)
	fire.SecondaryColor = Color3.fromRGB(255, 220, 60)
	fire.Parent = holder
	hatBase(ctx, 2.0)
end
ACCESSORIES.visor = function(ctx: Ctx)
	local w = widthAt(0.5)
	local visor = ctx.blob(
		"Visor",
		Vector3.new((w + 0.12) * 2, 0.65, (w * RZ / RX + 0.12) * 2),
		CFrame.new(0, 0.5, 0),
		Color3.fromRGB(60, 230, 255),
		Enum.Material.Neon
	)
	visor.Transparency = 0.25
end
ACCESSORIES.headphones = function(ctx: Ctx)
	ctx.add(
		"Band",
		Vector3.new(0.18, 0.18, 3.1),
		CFrame.new(0, 1.55, 0) * CFrame.Angles(0, math.pi / 2, 0),
		INK
	)
	for side = -1, 1, 2 do
		ctx.add(
			"EarCup",
			Vector3.new(0.45, 0.85, 0.85),
			CFrame.new(side * 1.35, 0.95, 0),
			Color3.fromRGB(60, 230, 255),
			Enum.Material.Neon,
			Enum.PartType.Cylinder
		)
	end
end
ACCESSORIES.headband = function(ctx: Ctx)
	local w = widthAt(1.0)
	ctx.blob(
		"Headband",
		Vector3.new((w + 0.08) * 2, 0.35, (w * RZ / RX + 0.08) * 2),
		CFrame.new(0, 1.0, 0),
		RED
	)
	for side = -1, 1, 2 do
		ctx.blob(
			"Tail",
			Vector3.new(0.25, 0.7, 0.1),
			CFrame.new(side * 0.2, 0.65, 1.2) * CFrame.Angles(0.5, 0, side * 0.4),
			RED
		)
	end
end
ACCESSORIES.muscles = function(ctx: Ctx)
	ctx.armThickness = 0.55
end
ACCESSORIES.goldchain = function(ctx: Ctx)
	local w = widthAt(-0.25)
	ctx.blob(
		"Chain",
		Vector3.new((w + 0.06) * 2, 0.2, (w * RZ / RX + 0.06) * 2),
		CFrame.new(0, -0.25, 0),
		GOLD,
		Enum.Material.Metal
	)
	ctx.blob(
		"Medal",
		Vector3.new(0.45, 0.45, 0.12),
		onFront(0, -0.42, 0.1),
		GOLD,
		Enum.Material.Metal
	)
end
ACCESSORIES.scepter = function(ctx: Ctx)
	local hand = Vector3.new(2.05, 1.25, -0.1)
	ctx.add(
		"Scepter",
		Vector3.new(0.14, 2.4, 0.14),
		CFrame.new(hand + Vector3.new(0, 0.2, -0.1)),
		GOLD,
		Enum.Material.Metal
	)
	ctx.blob(
		"ScepterGem",
		Vector3.new(0.45, 0.45, 0.45),
		CFrame.new(hand + Vector3.new(0, 1.45, -0.1)),
		RED,
		Enum.Material.Neon
	)
end
ACCESSORIES.orbit = function(ctx: Ctx)
	local ring = ctx.blob(
		"Orbit",
		Vector3.new(4.4, 0.08, 4.4),
		CFrame.Angles(0.35, 0, 0.2),
		Color3.fromRGB(180, 140, 255),
		Enum.Material.Neon
	)
	ring.Transparency = 0.45
	ctx.blob(
		"Moon",
		Vector3.new(0.45, 0.45, 0.45),
		CFrame.new(2.1, 0.5, -0.3),
		Color3.fromRGB(255, 220, 120),
		Enum.Material.Neon
	)
	particles(
		ctx,
		Color3.fromRGB(220, 200, 255),
		8,
		"rbxasset://textures/particles/sparkles_main.dds"
	)
end
local function wings(ctx: Ctx, color: Color3, material: Enum.Material)
	for side = -1, 1, 2 do
		local wing = ctx.blob(
			"Wing",
			Vector3.new(1.6, 2.4, 0.3),
			CFrame.new(side * 1.25, 0.5, 1.15) * CFrame.Angles(0, side * 0.5, side * -0.5),
			color,
			material
		)
		wing.Transparency = if material == Enum.Material.Glass then 0.2 else 0
	end
end
ACCESSORIES.ghostwings = function(ctx: Ctx)
	wings(ctx, Color3.fromRGB(150, 190, 255), Enum.Material.Glass)
end
ACCESSORIES.angelwings = function(ctx: Ctx)
	wings(ctx, WHITE, Enum.Material.SmoothPlastic)
end
ACCESSORIES.halo = function(ctx: Ctx)
	local halo = ctx.blob(
		"Halo",
		Vector3.new(1.7, 0.12, 1.7),
		CFrame.new(0, ctx.headTop + 1.1, 0),
		GOLD,
		Enum.Material.Neon
	)
	halo.Transparency = 0.15
end

-- Accessories that read ctx.headTop (placed after hats) or change the base build.
local LATE = { halo = true }
local EARLY = { muscles = true, glowingeyes = true, pacifier = true, ninjamask = true }

---------------------------------------------------------------------------
-- Rarity effects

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
	local function light(color: Color3, range: number, brightness: number)
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = range * ctx.s
		l.Brightness = brightness
		l.Parent = ctx.root
	end

	-- Glowing disc under the feet (Epic and up), welded to the root.
	local function aura(color: Color3, diameter: number, transparency: number)
		local disc = Instance.new("Part")
		disc.Name = "Aura"
		disc.Shape = Enum.PartType.Cylinder
		disc.Size = Vector3.new(0.15, diameter * ctx.s, diameter * ctx.s)
		disc.CFrame = ctx.root.CFrame
			* CFrame.new(0, -PapaModels.FOOT_OFFSET * ctx.s + 0.08, 0)
			* CFrame.Angles(0, 0, math.pi / 2)
		disc.Color = color
		disc.Material = Enum.Material.Neon
		disc.Transparency = transparency
		disc.CastShadow = false
		disc.CanCollide = false
		disc.CanQuery = false
		disc.CanTouch = false
		disc.Massless = true
		disc.Anchored = false
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = ctx.root
		weld.Part1 = disc
		weld.Parent = disc
		disc.Parent = ctx.root.Parent
	end
	-- Column of light rising from the feet (Mythic and Secret).
	local function pillar(color: ColorSequence, width: number)
		local bottom = Instance.new("Attachment")
		bottom.Name = "PillarBottom"
		bottom.Position = Vector3.new(0, -PapaModels.FOOT_OFFSET * ctx.s, 0)
		bottom.Parent = ctx.root
		local top = Instance.new("Attachment")
		top.Name = "PillarTop"
		top.Position = Vector3.new(0, 16 * ctx.s, 0)
		top.Parent = ctx.root
		local beam = Instance.new("Beam")
		beam.Name = "LightPillar"
		beam.Attachment0 = bottom
		beam.Attachment1 = top
		beam.Color = color
		beam.Width0 = width * ctx.s
		beam.Width1 = width * 0.4 * ctx.s
		beam.LightEmission = 1
		beam.FaceCamera = true
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = ctx.root
	end

	-- Each tier reads differently at a glance, without turning Papas into glowing balls:
	-- Common nothing, Uncommon a few twinkles, Rare sparkles + soft light, Epic an
	-- aura and rising motes, Legendary golden rays, Mythic a light pillar, Secret a
	-- rainbow pillar and glitter.
	if rarity == "Uncommon" then
		emitter(ColorSequence.new(info.color), 1.5, 0.15, 1)
	elseif rarity == "Rare" then
		emitter(ColorSequence.new(info.color), 4, 0.25, 1.5)
	elseif rarity == "Epic" then
		local motes = emitter(ColorSequence.new(info.color), 8, 0.35, 1.5)
		motes.Acceleration = Vector3.new(0, 3, 0)
		light(info.color, 8, 1)
		aura(info.color, 3.6, 0.55)
	elseif rarity == "Legendary" then
		local rays = emitter(ColorSequence.new(Color3.fromRGB(255, 210, 60)), 6, 0.5, 2.5)
		rays.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		light(Color3.fromRGB(255, 200, 60), 10, 1.3)
		aura(Color3.fromRGB(255, 200, 60), 4.2, 0.45)
	elseif rarity == "Mythic" then
		emitter(ColorSequence.new(info.color, Color3.fromRGB(255, 200, 240)), 10, 0.45, 2)
		light(info.color, 12, 1.6)
		aura(info.color, 4.6, 0.4)
		pillar(ColorSequence.new(info.color, Color3.fromRGB(255, 220, 250)), 3)
	elseif rarity == "Secret" then
		local rainbow = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 60)),
			ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 180, 40)),
			ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 255, 60)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(60, 255, 120)),
			ColorSequenceKeypoint.new(0.8, Color3.fromRGB(60, 160, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 80, 255)),
		})
		emitter(rainbow, 16, 0.45, 2.5)
		local glitter = emitter(ColorSequence.new(WHITE), 10, 0.2, 4)
		glitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		light(WHITE, 12, 1.8)
		aura(Color3.fromRGB(255, 255, 255), 5, 0.35)
		pillar(rainbow, 3.4)
	end
end

---------------------------------------------------------------------------
-- Generated mesh models

local function meshTemplate(def: PapaDef): Model?
	local folder = ReplicatedStorage:FindFirstChild(PapaModels.MESH_FOLDER)
	local template = folder and folder:FindFirstChild(def.id)
	return if template and template:IsA("Model") then template else nil
end

-- Generated templates are stored normalised by MeshService: bottom-centre at the
-- origin, facing -Z, PapaModels.HEIGHT studs tall at scale 1.
local function attachMesh(ctx: Ctx, template: Model)
	local copy = template:Clone()
	copy:ScaleTo(ctx.s)
	local offset = ctx.root.CFrame * CFrame.new(0, -PapaModels.FOOT_OFFSET * ctx.s, 0)
	copy:PivotTo(offset)
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
			d.Parent = ctx.model
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = ctx.root
			weld.Part1 = d
			weld.Parent = d
			if ctx.golden then
				d.Color = GOLD
			end
		end
	end
	copy:Destroy()
	ctx.root.Transparency = 1
end

---------------------------------------------------------------------------

function PapaModels.build(def: PapaDef, options: BuildOptions?): Model
	local opts: BuildOptions = options or {}
	local s = (opts.scale or 1) * def.scale
	local golden = opts.golden == true

	local model = Instance.new("Model")
	model.Name = def.id
	model:SetAttribute("PapaId", def.id)
	model:SetAttribute("Golden", golden)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- never half-streamed

	local bodyColor = if golden then GOLD else def.body
	local bodyMaterial = if golden
		then Enum.Material.Foil
		else (def.material or Enum.Material.SmoothPlastic)

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(RX * 2, RY * 2, RZ * 2) * s
	root.Color = bodyColor
	root.Material = bodyMaterial
	if bodyMaterial == Enum.Material.Glass then
		root.Transparency = 0.15
	end
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CFrame = CFrame.identity
	root.Parent = model
	model.PrimaryPart = root

	local currentParent: Instance = model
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
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = currentParent
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = p
		weld.Parent = p
		return p
	end
	local function blob(
		name: string,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: Enum.Material?
	): Part
		local p = add(name, size, offset, color, material)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end

	local ctx: Ctx = {
		model = model,
		root = root,
		s = s,
		def = def,
		golden = golden,
		add = add,
		blob = blob,
		headTop = RY - 0.05,
		hideMouth = false,
		armsDown = def.mood == "sleepy" or def.mood == "smug",
		armThickness = 0.32,
		eyeColor = WHITE,
		pupilColor = PUPIL,
		pupilMaterial = Enum.Material.SmoothPlastic,
		group = function(name: string, pivot: Vector3, fn: () -> ()): Model
			local g = Instance.new("Model")
			g.Name = name
			g.Parent = model
			local previous = currentParent
			currentParent = g
			fn()
			currentParent = previous
			g.WorldPivot = root.CFrame * CFrame.new(pivot * s)
			return g
		end,
	}

	local template = meshTemplate(def)
	if template then
		attachMesh(ctx, template)
	else
		local body = Instance.new("SpecialMesh")
		body.MeshType = Enum.MeshType.Sphere
		body.Parent = root
		for _, key in def.acc do
			if EARLY[key] then
				ACCESSORIES[key](ctx)
			end
		end
		buildBody(ctx)
		buildFace(ctx)
		for _, key in def.acc do
			local builder = ACCESSORIES[key]
			if not builder then
				warn(`[PapaModels] unknown accessory: {key}`)
			elseif not EARLY[key] and not LATE[key] then
				builder(ctx)
			end
		end
		buildSprouts(ctx)
		for _, key in def.acc do
			if LATE[key] then
				ACCESSORIES[key](ctx)
			end
		end
	end

	if opts.effects ~= false then
		addRarityEffects(ctx)
		if golden then
			shimmer(ctx, GOLD)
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
	gui.StudsOffsetWorldSpace =
		Vector3.new(0, (PapaModels.HEIGHT - PapaModels.FOOT_OFFSET + 1.2) * def.scale, 0)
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
		l.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
		l.TextScaled = true
		l.TextColor3 = color
		l.Text = text
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = Color3.fromRGB(30, 25, 40)
		stroke.Parent = l
		l.Parent = gui
	end

	line((if golden then "GOLDEN " else "") .. Format.upper(info.label), info.color, 18)
	line(def.name, Color3.new(1, 1, 1), 24)
	line(incomeText, Color3.fromRGB(120, 255, 120), 20)
	line(priceText, Color3.fromRGB(255, 210, 60), 22)
end

return PapaModels
