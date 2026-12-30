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
}

local Mounts = {}
local player = Players.LocalPlayer
local SIT = "rbxassetid://2506281703"
local CEILING = 460
local FLAT = Vector3.new(1, 0, 1)
local rig: Rig? = nil
local owned: { string } = {}
local choice = ""
local jumpAsked, sinking = 0, false

local function unseat()
	local old = rig
	rig = nil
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
		elseif mount.fly > 0 and rising and not tired then
			setGliding(r, true)
			r.velocity = Vector3.new(r.velocity.X, 26, r.velocity.Z)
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
	local target = wish * (player:GetAttribute("MountSpeed") or 20)
	local gap = floorUnder(r, high + 10)

	if swims then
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
	else
		if tired then
			target = Vector3.new(target.X, math.min(target.Y, -12), target.Z)
		end
		if position.Y > CEILING then
			target = Vector3.new(target.X, math.min(target.Y, CEILING - position.Y), target.Z)
		end
		if depth < 0 and position.Y - above < 5 then
			target = Vector3.new(target.X, math.max(target.Y, 5 - (position.Y - above)), target.Z)
		elseif gap and gap < high + 0.8 and target.Y <= 0.5 and os.clock() - r.tookOff > 0.6 then
			setGliding(r, false)
			return
		end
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
	Pads.show("Descend", rig ~= nil)
	RunService.PreSimulation:Connect(step)
end

return Mounts
