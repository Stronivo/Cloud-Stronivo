--!strict
-- The Great Kiln: a plume that swells into an eruption, bombs thrown from the
-- crater, ash in the air, and the cinders the server drops near players.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local WorldDef = require(ReplicatedStorage:WaitForChild("Shared").WorldDef)
local Motes = require(script.Parent.Parent.Motes)
local Net = require(script.Parent.Parent.Net)
local Now = require(script.Parent.Parent.Now)
local Shake = require(script.Parent.Parent.Shake)
local Sound = require(script.Parent.Parent.Sound)

local Volcano = {}
local rgb = Color3.fromRGB
local HOT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 214, 120)),
	ColorSequenceKeypoint.new(0.3, rgb(255, 120, 34)),
	ColorSequenceKeypoint.new(1, rgb(120, 22, 10)),
})
local FELT, GRAVITY, MAX_BOMBS = 1500, 46, 16
local random = Random.new()

type Bomb = { part: Part, speed: Vector3 }
local bombs: { Bomb } = {}

local function rock(size: number): Part
	local part = Motes.box("Cinder", Vector3.one * size)
	part.Shape, part.Material = Enum.PartType.Ball, Enum.Material.Neon
	part.Color, part.Transparency = rgb(255, 104, 30), 0
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position, bottom.Position = Vector3.yAxis * size * 0.42, Vector3.yAxis * -size * 0.42
	top.Parent, bottom.Parent = part, part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = top, bottom
	trail.Color, trail.LightEmission, trail.LightInfluence = HOT, 0.8, 0
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.WidthScale = NumberSequence.new(1, 0.1)
	trail.Lifetime, trail.FaceCamera = 1.1, true
	trail.Parent = part
	Motes.emitter("smoke", part, {
		Rate = 14,
		Lifetime = NumberRange.new(1.2, 2),
		Speed = NumberRange.new(0, 1),
		Size = NumberSequence.new(size * 0.9, size * 2.6),
		Transparency = NumberSequence.new(0.5, 1),
		Color = ColorSequence.new(rgb(70, 60, 60)),
		Rotation = NumberRange.new(0, 360),
	})
	return part
end

local function burst(at: Vector3, size: number)
	local part = Motes.box("Burst", Vector3.one)
	part.Position = at + Vector3.yAxis
	local fire = Motes.emitter("fire", part, {
		Enabled = false,
		Lifetime = NumberRange.new(0.3, 0.7),
		Speed = NumberRange.new(6 * size, 16 * size),
		SpreadAngle = Vector2.new(70, 70),
		Drag = 3,
		Size = NumberSequence.new(3 * size, 0.6 * size),
		Color = HOT,
		LightEmission = 0.8,
		LightInfluence = 0,
		Brightness = 2,
	})
	local dust = Motes.emitter("smoke", part, {
		Enabled = false,
		Lifetime = NumberRange.new(1.2, 2.4),
		Speed = NumberRange.new(4 * size, 10 * size),
		SpreadAngle = Vector2.new(75, 75),
		Drag = 2,
		Size = NumberSequence.new(2.5 * size, 7 * size),
		Rotation = NumberRange.new(0, 360),
		Transparency = NumberSequence.new(0.35, 1),
		Color = ColorSequence.new(rgb(84, 72, 70)),
	})
	local chips = Motes.emitter("sparkles", part, {
		Enabled = false,
		Lifetime = NumberRange.new(0.6, 1.3),
		Speed = NumberRange.new(14 * size, 30 * size),
		SpreadAngle = Vector2.new(65, 65),
		Acceleration = Vector3.new(0, -50, 0),
		Size = NumberSequence.new(0.5 * size, 0.1),
		Color = ColorSequence.new(rgb(255, 170, 80)),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 3,
	})
	fire:Emit(16)
	dust:Emit(12)
	chips:Emit(26)
	Debris:AddItem(part, 3)
end

-- Its rim shows where it lands (the server also sends a Telegraph).
local function cinder(at: Vector3, seconds: number)
	local part = rock(3.4)
	local from = at + Vector3.new(420 - at.X, 0, -620 - at.Z) * 0.35 + Vector3.yAxis * 230
	part.Position = from
	TweenService
		:Create(
			part,
			TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = at }
		)
		:Play()
	task.delay(seconds, function()
		part.Transparency = 1
		Debris:AddItem(part, 1)
		burst(at, 1.2)
		Sound.play("impact", { at = at, reach = 260, pitch = random:NextNumber(0.85, 1.1) })
		local camera = workspace.CurrentCamera
		if camera then
			Shake.add(0.75 * math.clamp(1 - (camera.CFrame.Position - at).Magnitude / 90, 0, 1))
		end
	end)
end

local function throw(crater: Vector3)
	local part = rock(random:NextNumber(6, 13))
	local angle = random:NextNumber(0, math.pi * 2)
	part.Position = crater + Vector3.new(math.cos(angle), 0, math.sin(angle)) * random:NextNumber(0, 40)
	local out, up = random:NextNumber(18, 74), random:NextNumber(80, 150)
	table.insert(
		bombs,
		{ part = part, speed = Vector3.new(math.cos(angle) * out, up, math.sin(angle) * out) }
	)
end

local function fly(dt: number)
	for i = #bombs, 1, -1 do
		local bomb = bombs[i]
		bomb.speed -= Vector3.yAxis * GRAVITY * dt
		local at = bomb.part.Position + bomb.speed * dt
		bomb.part.Position = at
		if bomb.speed.Y < 0 and at.Y < WorldDef.heightAt(at.X, at.Z) then
			burst(at, 3)
			bomb.part.Transparency = 1
			Debris:AddItem(bomb.part, 1.2)
			table.remove(bombs, i)
		end
	end
end

function Volcano.start()
	Net.on("Cinder", cinder)
	local vent: Instance? = nil
	while not vent do
		task.wait(1)
		local plume = workspace:FindFirstChild("Plume", true)
		vent = plume and plume:FindFirstChild("Vent")
	end
	local site = WorldDef.site("firingfloor")
	local crater = Vector3.new(site.x, 330, site.z)
	local smoke, sparks: ParticleEmitter?
	for _, child in vent:GetChildren() do
		if child:IsA("ParticleEmitter") then
			if child.Texture:find("smoke") then
				smoke = child
			else
				sparks = child
			end
		end
	end
	local core = Motes.box("Crater", Vector3.new(60, 4, 60))
	core.Position = crater
	local fountain = Motes.emitter("fire", core, {
		Rate = 0,
		Lifetime = NumberRange.new(2.2, 3.6),
		Speed = NumberRange.new(110, 215),
		SpreadAngle = Vector2.new(13, 13),
		Acceleration = Vector3.new(0, -52, 0),
		Size = Motes.curve(0, 34, 0.4, 46, 1, 10),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
		Color = HOT,
		Transparency = Motes.curve(0, 0.3, 0.5, 0.15, 1, 1),
		LightEmission = 0.75,
		LightInfluence = 0,
		Brightness = 2.4,
	})
	local column = Motes.emitter("smoke", core, {
		Rate = 0,
		Lifetime = NumberRange.new(9, 14),
		Speed = NumberRange.new(60, 96),
		SpreadAngle = Vector2.new(9, 9),
		Drag = 0.12,
		Size = Motes.curve(0, 70, 0.3, 170, 1, 380),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-14, 14),
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(214, 92, 40)),
			ColorSequenceKeypoint.new(0.12, rgb(92, 56, 50)),
			ColorSequenceKeypoint.new(1, rgb(52, 48, 52)),
		}),
		Transparency = Motes.curve(0, 0.6, 0.06, 0.05, 0.7, 0.2, 1, 1),
		LightInfluence = 0.7,
	})
	local ashBox = Motes.box("Ash", Vector3.new(110, 1, 110))
	local ash = Motes.emitter("smoke", ashBox, {
		EmissionDirection = Enum.NormalId.Bottom,
		Rate = 0,
		Lifetime = NumberRange.new(6, 9),
		Speed = NumberRange.new(4, 8),
		SpreadAngle = Vector2.new(30, 30),
		Size = NumberSequence.new(0.22, 0.16),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-120, 120),
		Transparency = Motes.curve(0, 1, 0.1, 0.1, 0.9, 0.2, 1, 1),
		Color = ColorSequence.new(rgb(150, 142, 138), rgb(84, 78, 78)),
		LightInfluence = 0.9,
	})
	RunService.Heartbeat:Connect(fly)

	local blown, nextBomb = -1, 0
	while true do
		task.wait(1 / 15)
		local power, camera = Now.eruption, workspace.CurrentCamera
		if not camera then
			continue
		end
		local eye = camera.CFrame.Position
		local close = math.clamp(1.15 - (eye - crater).Magnitude / FELT, 0, 1)
		local fire = math.clamp((power - 0.12) / 0.88, 0, 1)
		fountain.Rate, column.Rate = 48 * fire, 11 * fire
		if smoke and sparks then
			smoke.Rate, sparks.Rate = 5 * (1 - fire), 26 + 90 * fire
		end
		ash.Rate = 130 * fire * close
		ashBox.CFrame = CFrame.new(eye + camera.CFrame.LookVector * 30 + Vector3.yAxis * 26)
		Shake.hold(if power > 0 then close * (0.05 + 0.13 * power) else 0)
		if fire > 0 then
			if blown ~= Now.number and Now.since < 12 then
				Sound.play("blast", { volume = 0.35 + close * 0.9 })
				Shake.add(close * 0.8)
			end
			blown = Now.number
			if fire > 0.25 and os.clock() > nextBomb and #bombs < MAX_BOMBS then
				nextBomb = os.clock() + random:NextNumber(0.12, 0.5)
				throw(crater)
			end
		end
	end
end

return Volcano
