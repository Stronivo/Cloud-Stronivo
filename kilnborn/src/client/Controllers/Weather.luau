--!strict
-- Weather that can be touched: rain and its splashes, lightning, and what
-- drifts in the air of each region. All of it follows the camera.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldDef = require(ReplicatedStorage:WaitForChild("Shared").WorldDef)
local Heavens = require(script.Parent.Heavens)
local Motes = require(script.Parent.Parent.Motes)
local Now = require(script.Parent.Parent.Now)
local Quality = require(script.Parent.Parent.Quality)
local Shake = require(script.Parent.Parent.Shake)
local Sound = require(script.Parent.Parent.Sound)

local Weather = { covered = false } -- something is overhead
local rgb = Color3.fromRGB
local DOWN = Enum.NormalId.Bottom
local SPLASHES = 10
local THUNDER_SPEED = 900 -- studs a second
local random = Random.new()

-- what floats about, by region: colour, how much by day, how much by night
local DRIFT: { [string]: { any } } = {
	paperwood = { rgb(214, 255, 120), 0, 16 },
	stacks = { rgb(170, 220, 255), 0, 7 },
	slagmarch = { rgb(255, 128, 48), 5, 12 },
	greatkiln = { rgb(255, 104, 36), 10, 18 },
	saltmirror = { rgb(150, 236, 255), 0, 12 },
}

local function streaks(name: string, width: number, rate: number, size: number, clear: number)
	local part = Motes.box(name, Vector3.new(width, 1, width))
	local drops = Motes.emitter("sparkles", part, {
		EmissionDirection = DOWN,
		Rate = 0,
		Lifetime = NumberRange.new(0.6),
		Speed = NumberRange.new(88, 104),
		Size = NumberSequence.new(size),
		Squash = NumberSequence.new(-3),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Transparency = Motes.curve(0, 1, 0.1, clear, 0.9, clear, 1, 1),
		Color = ColorSequence.new(rgb(198, 214, 228)),
		LightEmission = 0.12,
		LightInfluence = 0.75,
		WindAffectsDrag = true,
		Drag = 0.15,
	})
	return { part = part, drops = drops, rate = rate }
end

local function bolt(from: Vector3, to: Vector3, thick: number, parent: Instance, forks: number)
	local steps = 9
	local a = from
	local wander = (to - from).Magnitude * 0.055
	for i = 1, steps do
		local b = from:Lerp(to, i / steps)
		if i < steps then
			b += random:NextUnitVector() * wander
		end
		local part = Motes.box("Bolt", Vector3.new(thick, thick, (b - a).Magnitude + thick), parent)
		part.Transparency, part.Material = 0, Enum.Material.Neon
		part.Color, part.CFrame = rgb(226, 232, 255), CFrame.lookAt((a + b) / 2, b)
		if forks > 0 and i > 2 and random:NextNumber() < 0.4 then
			local side = (to - from).Unit + random:NextUnitVector() * 0.8
			bolt(b, b + side * (to - from).Magnitude * 0.28, thick * 0.45, parent, forks - 1)
		end
		a = b
	end
end

local function strike(eye: Vector3)
	local angle, reach = random:NextNumber(0, math.pi * 2), random:NextNumber(260, 1100)
	local x, z = eye.X + math.cos(angle) * reach, eye.Z + math.sin(angle) * reach
	local foot = Vector3.new(x, math.max(WorldDef.heightAt(x, z), 0), z)
	local top = foot + Vector3.new(random:NextNumber(-140, 140), 620, random:NextNumber(-140, 140))
	local model = Instance.new("Model")
	model.Name = "Lightning"
	bolt(top, foot, 2 + reach / 320, model, 2)
	model.Parent = workspace
	Debris:AddItem(model, 0.7)
	task.spawn(function()
		local strength = math.clamp(1.15 - reach / 1500, 0.35, 1)
		for _, power in { 1, 0.25, 0.85, 0.5, 0.3, 0.12, 0 } do
			Heavens.flash = strength * power
			for _, part in model:GetChildren() do
				(part :: Part).Transparency = 1 - math.min(1, power * 1.3)
			end
			task.wait(0.06)
		end
	end)
	task.delay(reach / THUNDER_SPEED, function()
		local near = math.clamp(1 - reach / 1100, 0, 1)
		Sound.play(
			if near > 0.45 then "crack" else "thunder",
			{ volume = 0.5 + near * 0.7, pitch = random:NextNumber(0.9, 1.08) }
		)
		Shake.add(near * 0.45)
	end)
end

function Weather.start()
	local near = streaks("RainNear", 40, 1300, 0.5, 0.25)
	local far = streaks("RainFar", 110, 2600, 0.85, 0.4)
	local veil = Motes.emitter("smoke", far.part, {
		EmissionDirection = DOWN,
		Rate = 0,
		Lifetime = NumberRange.new(1.4),
		Speed = NumberRange.new(38, 52),
		Size = NumberSequence.new(26, 34),
		Rotation = NumberRange.new(0, 360),
		Transparency = Motes.curve(0, 1, 0.3, 0.94, 0.8, 0.95, 1, 1),
		Color = ColorSequence.new(rgb(178, 190, 200)),
		LightInfluence = 1,
	})
	local drift = Motes.box("Drift", Vector3.new(90, 16, 90))
	local lights = Motes.emitter("sparkles", drift, {
		Rate = 0,
		Lifetime = NumberRange.new(4, 7),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 0.25, 0),
		Size = Motes.curve(0, 0.15, 0.5, 0.42, 1, 0.1),
		Transparency = Motes.curve(0, 1, 0.15, 0.1, 0.35, 0.8, 0.5, 0.1, 0.7, 0.75, 0.85, 0.1, 1, 1),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 3,
	})
	local splashes: { ParticleEmitter } = {}
	local ground = Motes.box("Splashes", Vector3.one * 0.1)
	for i = 1, SPLASHES do
		local spot = Instance.new("Attachment")
		spot.Parent = ground
		splashes[i] = Motes.emitter("smoke", spot, {
			Enabled = false,
			Lifetime = NumberRange.new(0.16, 0.3),
			Speed = NumberRange.new(2, 6),
			SpreadAngle = Vector2.new(55, 55),
			Acceleration = Vector3.new(0, -24, 0),
			Size = NumberSequence.new(0.14, 0.4),
			Transparency = NumberSequence.new(0.45, 1),
			Color = ColorSequence.new(rgb(214, 226, 236)),
			LightInfluence = 0.8,
		})
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	local nextBolt = os.clock() + 6
	while true do
		local dt = task.wait(1 / 30)
		local camera = workspace.CurrentCamera
		if not camera or Now.still then
			continue
		end
		local eye, w = camera.CFrame.Position, Now.weather
		local character = Players.LocalPlayer.Character
		params.FilterDescendantsInstances = { character :: any }
		local fall = workspace.GlobalWind * -0.3 -- the wind carries drops along on their way down
		Weather.covered = workspace:Raycast(eye, Vector3.yAxis * 45, params) ~= nil
		local wet = if eye.Y < 0 then 0 else w.rain
		local share = if Quality.light then 0.4 else 1
		local ahead = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		near.part.CFrame = CFrame.new(eye + ahead * 9 + Vector3.new(0, 26, 0) + fall)
		far.part.CFrame = CFrame.new(eye + ahead * 52 + Vector3.new(0, 34, 0) + fall)
		near.drops.Rate = if Weather.covered then 0 else near.rate * wet * share
		far.drops.Rate = far.rate * wet * share
		veil.Rate = 26 * wet * share

		if wet > 0.05 then
			for _, splash in splashes do
				if random:NextNumber() < wet * dt * 26 then
					local x, z = random:NextNumber(-26, 26), random:NextNumber(-26, 26)
					local hit = workspace:Raycast(
						eye + ahead * 16 + Vector3.new(x, 18, z),
						Vector3.yAxis * -70,
						params
					)
					if hit then
						(splash.Parent :: Attachment).WorldPosition = hit.Position
						splash:Emit(3)
					end
				end
			end
		end

		local kind = DRIFT[Players.LocalPlayer:GetAttribute("Region") or ""]
		if kind then
			lights.Color = ColorSequence.new(kind[1])
			lights.Rate = (kind[2] + (kind[3] - kind[2]) * Now.night) * (1 - wet) * share
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			drift.CFrame = CFrame.new((if root then root.Position else eye) + ahead * 25 + Vector3.yAxis * 4)
		end

		if w.storm < 0.5 then
			nextBolt = os.clock() + random:NextNumber(2, 6)
		elseif os.clock() > nextBolt then
			nextBolt = os.clock() + random:NextNumber(5, 14)
			strike(eye)
		end
	end
end

return Weather
