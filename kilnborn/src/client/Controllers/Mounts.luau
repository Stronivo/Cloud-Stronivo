--!strict
-- Whistle, climb on, steer. On the ground the Humanoid walks as usual, only
-- higher and faster. In the air and under water this module moves the rider.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Defs = require(Shared.Creatures)
local Riding = require(Shared.Util.Riding)
local WorldDef = require(Shared.WorldDef)
local Net = require(script.Parent.Parent.Net)
local Pads = require(script.Parent.Parent.UI.Pads)
local Now = require(script.Parent.Parent.Now)
local Sound = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)
local Toasts = require(script.Parent.Toasts)

type Rig = {
	kind: string,
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	drive: LinearVelocity,
	aim: AlignOrientation,
	attachment: Attachment,
	sit: AnimationTrack?,
	gliding: boolean,
	velocity: Vector3,
	facing: Vector3,
	bank: number,
	tookOff: number,
	way: Vector3, -- where the flight path points
	pace: number, -- and how fast it runs
	store: number, -- speed saved up in a dive
	crouch: number?, -- when the jump into the air began
	falling: number?,
	roll: number, -- 0 to 1 through a barrel roll, 0 when not rolling
	rollSide: number,
}

local Mounts = { dip = 0 } -- how low the mount crouches before a leap
local player = Players.LocalPlayer
local SIT = "rbxassetid://2506281703"
local CEILING = 460
local CROUCH, LEAP = 0.16, 34
local ROLL_TIME = 0.62
local LEAN = math.rad(50)
local FLAT = Vector3.new(1, 0, 1)
local rig: Rig? = nil
local owned: { string } = {}
local choice = ""
local jumpAsked, sinking = 0, false
local nextRoll = 0

local function unseat()
	local old = rig
	rig = nil
	Mounts.dip = 0
	if not old then
		return
	end
	if old.sit then
		old.sit:Stop(0.15)
	end
	old.drive:Destroy()
	old.aim:Destroy()
	old.attachment:Destroy()
	if old.humanoid.Parent then
		old.humanoid:SetStateEnabled(Enum.HumanoidStateType.Swimming, true)
		if old.gliding and old.humanoid.Health > 0 then
			old.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end
	end
end

local function seat(character: Model, kind: string)
	unseat()
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "Reins"
	attachment.Parent = root
	local drive = Instance.new("LinearVelocity")
	drive.Attachment0 = attachment
	drive.RelativeTo = Enum.ActuatorRelativeTo.World
	drive.ForceLimitsEnabled = false
	drive.Enabled = false
	drive.Parent = root
	local aim = Instance.new("AlignOrientation")
	aim.Mode = Enum.OrientationAlignmentMode.OneAttachment
	aim.Attachment0 = attachment
	aim.Responsiveness, aim.MaxTorque = 22, math.huge
	aim.Enabled = false
	aim.Parent = root
	local sit: AnimationTrack? = nil
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		local animation = Instance.new("Animation")
		animation.AnimationId = SIT
		local track = animator:LoadAnimation(animation)
		track.Priority, track.Looped = Enum.AnimationPriority.Action, true
		track:Play(0.15)
		sit = track
	end
	rig = {
		kind = kind,
		character = character,
		humanoid = humanoid,
		root = root,
		drive = drive,
		aim = aim,
		attachment = attachment,
		sit = sit,
		gliding = false,
		velocity = Vector3.zero,
		facing = (root.CFrame.LookVector * FLAT).Unit,
		bank = 0,
		tookOff = 0,
		way = root.CFrame.LookVector,
		pace = 0,
		store = 0,
		crouch = nil,
		falling = nil,
		roll = 0,
		rollSide = 1,
	}
end

local function setGliding(r: Rig, on: boolean)
	if r.gliding == on then
		return
	end
	r.gliding = on
	r.drive.Enabled, r.aim.Enabled = on, on
	r.humanoid:SetStateEnabled(Enum.HumanoidStateType.Swimming, not on)
	if on then
		r.velocity = r.root.AssemblyLinearVelocity
		r.facing = (r.root.CFrame.LookVector * FLAT).Unit
		r.tookOff = os.clock()
		r.pace, r.store, r.roll = r.velocity.Magnitude, 0, 0
		r.way = if r.pace > 4 then r.velocity.Unit else r.facing
	else
		r.root.CFrame = CFrame.lookAlong(r.root.Position, r.facing)
		r.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

local function floorUnder(r: Rig, reach: number): number?
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { r.character }
	params.IgnoreWater = true
	local hit = workspace:Raycast(r.root.Position, Vector3.new(0, -reach, 0), params)
	return if hit then hit.Distance else nil
end

-- Bends one direction toward another, no further than `most` radians.
local function bend(from: Vector3, to: Vector3, most: number): Vector3
	local angle = from:Angle(to)
	if angle <= most or angle < 0.001 then
		return to
	end
	local axis = from:Cross(to)
	if axis.Magnitude < 0.001 then
		axis = Vector3.yAxis -- straight behind: turn round level
	end
	return CFrame.fromAxisAngle(axis.Unit, most):VectorToWorldSpace(from).Unit
end

-- One moment of flight. The animal keeps its way and its speed; the rider only
-- asks for a direction.
local function fly(r: Rig, wish: Vector3, dt: number)
	local position = r.root.Position
	local above, high = Riding.perch(r.kind)
	local depth = WorldDef.heightAt(position.X, position.Z)
	local tired = player:GetAttribute("MountTired") == true
	local will = math.min(1, wish.Magnitude)
	local base = player:GetAttribute("MountSpeed") or 20
	r.store = Riding.momentum(r.store, if r.pace > 8 then r.way.Y else 0, dt)
	local target = Riding.airSpeed(base * will, r.store)
	-- wings need a moment to gather speed and longer to lose it
	r.pace += (target - r.pace) * (1 - math.exp(
		-(if target > r.pace then 1.7 else 0.9 + (1 - will) * 0.9) * dt
	))
	if will > 0.05 then
		-- hardly moving, it can turn on the spot
		r.way = if r.pace < 9 then wish.Unit else bend(r.way, wish.Unit, Riding.turnRate(r.pace) * dt)
	end
	local velocity = r.way * r.pace
	velocity += Vector3.yAxis * 24 * WorldDef.draftAt(position.X, position.Y, position.Z)

	if tired then
		velocity = Vector3.new(velocity.X, math.min(velocity.Y, -12), velocity.Z)
	end
	if position.Y > CEILING then
		velocity = Vector3.new(velocity.X, math.min(velocity.Y, CEILING - position.Y), velocity.Z)
	end
	local gap = floorUnder(r, high + 20)
	local flare = 0
	if depth < 0 and position.Y - above < 5 then
		velocity = Vector3.new(velocity.X, math.max(velocity.Y, 5 - (position.Y - above)), velocity.Z)
	elseif gap and velocity.Y < 0 and os.clock() - r.tookOff > 0.7 then
		-- the last few studs: wings open, speed bleeds off
		local room = math.max(0, gap - high)
		if room < 13 then
			flare = 1 - room / 13
			velocity = Vector3.new(velocity.X, math.max(velocity.Y, -(5 + room * 2.4)), velocity.Z)
			if will < 0.3 or wish.Y < -0.35 then
				r.pace *= math.exp(-2.4 * flare * dt)
			end
			if room < 0.8 and wish.Y <= 0.02 then
				setGliding(r, false)
				return
			end
		end
	end
	r.velocity = r.velocity:Lerp(velocity, 1 - math.exp(-11 * dt))
	r.drive.VectorVelocity = r.velocity

	local flat = r.velocity * FLAT
	local before = r.facing
	if flat.Magnitude > 3 then
		local blend = r.facing:Lerp(flat.Unit, 1 - math.exp(-9 * dt)) * FLAT
		if blend.Magnitude > 0.01 then
			r.facing = blend.Unit
		end
	end
	local turn = before:Cross(r.facing).Y / math.max(dt, 0.001)
	local lean = math.clamp(turn * 0.62 * math.clamp(r.pace / 30, 0.4, 1.3), -LEAN, LEAN)
	r.bank += (lean - r.bank) * math.min(1, dt * 5)
	local pitch = math.clamp(math.atan2(r.velocity.Y, math.max(flat.Magnitude, 12)), -1.05, 0.7)
		+ flare * 0.35
	local spin = 0
	if r.roll > 0 then
		r.roll = math.min(1, r.roll + dt / ROLL_TIME)
		local t = r.roll
		spin = r.rollSide * math.pi * 2 * t * t * (3 - 2 * t)
		if t >= 1 then
			r.roll = 0
		end
	end
	r.aim.Responsiveness = if r.roll > 0 then 90 else 22
	r.aim.CFrame = CFrame.lookAlong(Vector3.zero, r.facing) * CFrame.Angles(pitch, 0, r.bank + spin)
end

-- Out of the way sideways, all the way round. The server decides if it counted.
function Mounts.roll()
	local r = rig
	if not r or not r.gliding or r.roll > 0 or os.clock() < nextRoll or Riding.limits(r.kind).fly == 0 then
		return
	elseif
		(player:GetAttribute("MountStamina") or 0) < Config.Mount.RollCost
		or player:GetAttribute("MountTired")
	then
		return
	end
	nextRoll = os.clock() + Config.Mount.RollCooldown
	local right = r.facing:Cross(Vector3.yAxis)
	local side = r.humanoid.MoveDirection:Dot(right)
	side = if math.abs(side) > 0.15 then math.sign(side) elseif r.bank > 0 then -1 else 1
	r.roll, r.rollSide = 0.001, -side
	r.velocity += right * side * 46
	Net.fire("Dodge")
	Sound.play("lunge", { volume = 0.9, pitch = 0.8 })
end

local function step(dt: number)
	local r = rig
	local camera = workspace.CurrentCamera
	if not r or not camera then
		return
	end
	if not r.root.Parent or r.humanoid.Health <= 0 then
		unseat()
		return
	end
	local mount = Riding.limits(r.kind)
	local above, high = Riding.perch(r.kind)
	local position = r.root.Position
	local depth = WorldDef.heightAt(position.X, position.Z)
	local tired = player:GetAttribute("MountTired") == true
	local rising = os.clock() - jumpAsked < 0.2
		or UserInputService:IsKeyDown(Enum.KeyCode.Space)
		or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA)
	local swims = mount.swim > 0

	if not r.gliding then
		if swims and depth < -6 and position.Y - above < 0.5 then
			setGliding(r, true)
		elseif mount.fly > 0 then
			local now = os.clock()
			local loose = r.humanoid:GetState() == Enum.HumanoidStateType.Freefall
			r.falling = if loose then r.falling or now else nil
			if r.crouch and now - r.crouch > CROUCH then
				r.crouch, Mounts.dip = nil, 0
				setGliding(r, true)
				local run = r.velocity * FLAT
				r.velocity = run * 1.1 + Vector3.new(0, LEAP, 0)
				r.pace, r.way = math.max(run.Magnitude, 16), (r.facing + Vector3.yAxis * 0.7).Unit
				Sound.play("lunge", { volume = 0.6, pitch = 0.7 })
			elseif r.falling and now - r.falling > 0.3 and not tired and not floorUnder(r, high + 9) then
				-- over an edge: the wings open by themselves
				r.crouch, Mounts.dip = nil, 0
				setGliding(r, true)
			elseif r.crouch then
				Mounts.dip = math.sin(math.min(1, (now - r.crouch) / CROUCH) * math.pi * 0.5) * 1.3
			elseif rising and not tired then
				r.crouch = now
			end
			return
		else
			return
		end
	end
	if r.humanoid:GetState() ~= Enum.HumanoidStateType.Physics then
		r.humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end

	-- steer where the camera looks
	local look = camera.CFrame.LookVector
	local ahead = look * FLAT
	ahead = if ahead.Magnitude > 0.01 then ahead.Unit else r.facing
	local right = Vector3.new(-ahead.Z, 0, ahead.X)
	local input = r.humanoid.MoveDirection
	local forward, side = input:Dot(ahead), input:Dot(right)
	local wish = look * forward + right * side
	local lift = (if rising then 1 else 0) - (if sinking then 1 else 0)
	wish += Vector3.new(0, lift * 0.7, 0)
	if wish.Magnitude > 1 then
		wish = wish.Unit
	end
	if not swims then
		fly(r, wish, dt)
		return
	end
	local target = wish * (player:GetAttribute("MountSpeed") or 20)
	local gap = floorUnder(r, high + 10)

	-- the back stays above the surface, the bed stays below the belly
	local top = Config.World.WaterLevel - 0.6 + above
	if position.Y > top then
		target = Vector3.new(target.X, math.min(target.Y, (top - position.Y) * 4), target.Z)
	end
	if gap and gap < high + 1 then
		target = Vector3.new(target.X, math.max(target.Y, (high + 1 - gap) * 4), target.Z)
	end
	if depth > -4 and position.Y > -2 then
		setGliding(r, false)
		return
	end

	r.velocity = r.velocity:Lerp(target, 1 - math.exp(-3.2 * dt))
	r.drive.VectorVelocity = r.velocity

	-- face the way it moves, lean into turns
	local flat = r.velocity * FLAT
	local before = r.facing
	if flat.Magnitude > 4 then
		local blend = r.facing:Lerp(flat.Unit, 1 - math.exp(-6 * dt)) * FLAT
		if blend.Magnitude > 0.01 then
			r.facing = blend.Unit
		end
	end
	local turn = before:Cross(r.facing).Y / math.max(dt, 0.001)
	r.bank += (math.clamp(turn * 0.45, -0.6, 0.6) - r.bank) * math.min(1, dt * 4)
	local pitch = math.clamp(math.atan2(r.velocity.Y, math.max(flat.Magnitude, 12)), -0.7, 0.6)
	r.aim.CFrame = CFrame.lookAlong(Vector3.zero, r.facing) * CFrame.Angles(pitch, 0, r.bank)
end

-- In deep water a swimmer answers, anywhere else a walker or flier does.
local function whistle()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") then
		return
	end
	if character:GetAttribute("Mount") then
		Net.fire("Dismount")
		return
	end
	if #owned == 0 then
		Toasts.show("Nothing answers. Offer a wild creature its favourite treat first.", "info")
		return
	end
	local wet = root.Position.Y < 4 and WorldDef.heightAt(root.Position.X, root.Position.Z) < -5
	local pick = choice
	if (Riding.limits(pick).swim > 0) ~= wet then
		for _, kind in owned do
			if (Riding.limits(kind).swim > 0) == wet then
				pick = kind
				break
			end
		end
	end
	Net.fire("CallMount", pick)
end

local function nextChoice()
	if #owned > 1 then
		local at = table.find(owned, choice) or 0
		choice = owned[at % #owned + 1]
		Toasts.show(`{Defs[choice].name} will answer next.`, "info")
	end
end

local function bind(name: string, title: string, handler: (boolean) -> (), ...: Enum.KeyCode)
	ContextActionService:BindAction(name, function(_, state)
		if state == Enum.UserInputState.Begin then
			handler(true)
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			handler(false)
		end
		return Enum.ContextActionResult.Pass
	end, false, ...)
	Pads.add(name, title, handler)
end

function Mounts.start()
	Net.on("State", function(state)
		table.clear(owned)
		for kind in state.mounts do
			table.insert(owned, kind)
		end
		table.sort(owned)
		-- the saddle can arrive before the snapshot that lists it
		local riding = player.Character and player.Character:GetAttribute("Mount")
		if choice ~= riding and not table.find(owned, choice) then
			choice = owned[1] or ""
		end
		Pads.show("Whistle", #owned > 0)
		Pads.show("NextMount", #owned > 1)
	end)
	local function follow(character: Model)
		local function change()
			local kind = character:GetAttribute("Mount")
			-- nobody dodges in the saddle, so the two share a place
			Pads.show("Descend", kind ~= nil)
			Pads.show("Dodge", kind == nil)
			Pads.show("Roll", type(kind) == "string" and Riding.limits(kind).fly > 0)
			Pads.show("NextMount", kind == nil and #owned > 1)
			if type(kind) == "string" then
				choice = kind
				seat(character, kind)
			else
				unseat()
			end
		end
		character:GetAttributeChangedSignal("Mount"):Connect(change)
		change()
	end
	player.CharacterAdded:Connect(follow)
	if player.Character then
		follow(player.Character)
	end
	UserInputService.JumpRequest:Connect(function()
		jumpAsked = os.clock()
	end)
	bind("Whistle", "Ride", function(down)
		if down then
			whistle()
		end
	end, Enum.KeyCode.H, Enum.KeyCode.DPadUp)
	bind("NextMount", "Swap", function(down)
		if down then
			nextChoice()
		end
	end, Enum.KeyCode.G, Enum.KeyCode.DPadRight)
	bind("Descend", "Down", function(down)
		sinking = down
	end, Enum.KeyCode.C, Enum.KeyCode.ButtonX)
	Pads.show("Whistle", #owned > 0)
	Pads.show("NextMount", #owned > 1)
	bind("Roll", "Roll", function(down)
		if down then
			Mounts.roll()
		end
	end, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)
	Pads.show("Roll", rig ~= nil)
	Pads.show("Descend", rig ~= nil)
	RunService.PreSimulation:Connect(step)

	-- the view opens and falls back with speed, and leans a little into turns
	local rush, tilt = 0, 0
	RunService:BindToRenderStep("Flight", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local r, camera = rig, workspace.CurrentCamera
		local aloft = r ~= nil and r.gliding and Riding.limits(r.kind).fly > 0
		local goal = if r and aloft then math.clamp((r.velocity.Magnitude - 26) / 52, 0, 1) else 0
		rush += (goal - rush) * (1 - math.exp(-2.6 * dt))
		Now.rush = if aloft then rush else 0
		local steady = Store.profile ~= nil and not Store.profile.settings.shake
		tilt += ((if r and aloft and not steady then r.bank * 0.2 else 0) - tilt) * (1 - math.exp(-4 * dt))
		if camera.CameraType == Enum.CameraType.Custom and (rush > 0.002 or math.abs(tilt) > 0.002) then
			camera.FieldOfView = 70 + 12 * rush
			camera.CFrame *= CFrame.new(0, 0.6 * rush, 4.5 * rush) * CFrame.Angles(0, 0, tilt)
		elseif camera.FieldOfView > 70 and camera.FieldOfView < 71 then
			camera.FieldOfView = 70
		end
	end)
end

return Mounts
