--!strict
-- Fight input and feedback: swings, shots, danger circles, damage numbers.
local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Kit = require(script.Parent.Parent.UI.Kit)
local Net = require(script.Parent.Parent.Net)
local Pads = require(script.Parent.Parent.UI.Pads)
local Shake = require(script.Parent.Parent.Shake)
local Sound = require(script.Parent.Parent.Sound)

local Combat = {}
local player = Players.LocalPlayer
local profile: any = nil
local nextSwing, nextShot, nextDodge = 0, 0, 0
local tracks: { [string]: AnimationTrack } = {}
local ANIMS = { slash = "rbxassetid://522635514", lunge = "rbxassetid://522638767" }

local function body(): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return humanoid, root
	end
	return nil, nil
end

local function play(name: string, speed: number)
	local humanoid = body()
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	local track = tracks[name]
	if not track or track.Parent ~= animator then
		local animation = Instance.new("Animation")
		animation.AnimationId = ANIMS[name]
		track = animator:LoadAnimation(animation)
		track.Priority = Enum.AnimationPriority.Action
		track.Looped = false
		tracks[name] = track
	end
	track:Play(0.05, 1, speed)
end

local function faceCamera()
	local humanoid, root = body()
	local camera = workspace.CurrentCamera
	-- a flying or swimming mount decides where it points
	if humanoid and root and camera and humanoid:GetState() ~= Enum.HumanoidStateType.Physics then
		local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude > 0.05 then
			root.CFrame = CFrame.lookAlong(root.Position, look.Unit)
		end
	end
end

local function swing()
	local item = profile and Items[profile.equipped.weapon]
	if not item or not body() or os.clock() < nextSwing or player:GetAttribute("Blocking") then
		return
	end
	nextSwing = os.clock() + (item.cooldown or 0.6)
	faceCamera()
	play("slash", 0.55 / (item.cooldown or 0.55))
	Net.fire("Attack")
	Sound.play("swing", { volume = 0.7 })
end

local function shoot()
	local item = profile and Items[profile.equipped.bow]
	local camera = workspace.CurrentCamera
	if not item or not camera or not body() or os.clock() < nextShot then
		return
	end
	nextShot = os.clock() + (item.cooldown or 0.8)
	faceCamera()
	play("lunge", 1.4)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character :: any }
	local ray = camera.CFrame.LookVector * Config.Combat.ShotRange
	local hit = workspace:Raycast(camera.CFrame.Position, ray, params)
	Net.fire("Shoot", if hit then hit.Position else camera.CFrame.Position + ray)
end

local function dodge()
	local humanoid, root = body()
	if not humanoid or not root or os.clock() < nextDodge or player:GetAttribute("MountStamina") then -- riders roll instead
		return
	end
	if (player:GetAttribute("Stamina") or 0) < Config.Vitals.DodgeCost then
		return
	end
	nextDodge = os.clock() + Config.Combat.DodgeCooldown
	local way = if humanoid.MoveDirection.Magnitude > 0.1
		then humanoid.MoveDirection.Unit
		else -root.CFrame.LookVector
	root.AssemblyLinearVelocity = way * 62 + Vector3.new(0, 14, 0)
	Net.fire("Dodge")
	Sound.play("lunge", { volume = 0.6 })
end

local function effectPart(size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow =
		true, false, false, false, false
	part.Material = Enum.Material.Neon
	part.Size, part.Color = size, color
	return part
end

local function telegraph(at: Vector3, radius: number, seconds: number)
	local lay = CFrame.new(at + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local rim = effectPart(Vector3.new(0.4, radius * 2, radius * 2), Color3.fromRGB(150, 36, 24))
	rim.Shape, rim.CFrame, rim.Transparency = Enum.PartType.Cylinder, lay, 0.72
	local core = effectPart(Vector3.new(0.5, 1, 1), Color3.fromRGB(255, 96, 36))
	core.Shape, core.CFrame, core.Transparency = Enum.PartType.Cylinder, lay, 0.45
	rim.Parent, core.Parent = workspace, workspace
	TweenService:Create(
		core,
		TweenInfo.new(seconds, Enum.EasingStyle.Linear),
		{ Size = Vector3.new(0.5, radius * 2, radius * 2) }
	):Play()
	task.delay(seconds, function()
		rim:Destroy()
		TweenService:Create(
			core,
			TweenInfo.new(0.3),
			{ Transparency = 1, Size = Vector3.new(7, radius * 2.1, radius * 2.1) }
		):Play()
		Debris:AddItem(core, 0.35)
	end)
end

local function arrow(from: Vector3, to: Vector3)
	local distance = (to - from).Magnitude
	if distance < 1 then
		return
	end
	local shaft = effectPart(Vector3.new(0.16, 0.16, 3), Color3.fromRGB(226, 190, 120))
	shaft.Material = Enum.Material.Wood
	shaft.CFrame = CFrame.lookAt(from, to)
	shaft.Parent = workspace
	local flight = distance / 300
	Sound.play("loose", { at = from, reach = 140 })
	task.delay(flight, Sound.play, "stick", { at = to, reach = 120, volume = 0.8 })
	TweenService:Create(
		shaft,
		TweenInfo.new(flight, Enum.EasingStyle.Linear),
		{ CFrame = CFrame.lookAt(from, to) + (to - from) }
	):Play()
	Debris:AddItem(shaft, flight + 1.5)
end

local function number(at: Vector3, amount: number, crit: boolean, onPlayer: boolean)
	local anchor = effectPart(Vector3.one * 0.2, Color3.new())
	anchor.Transparency = 1
	anchor.Position = at + Vector3.new(math.random() * 2 - 1, 1.5, math.random() * 2 - 1)
	local gui = Instance.new("BillboardGui")
	gui.Size, gui.AlwaysOnTop, gui.MaxDistance = UDim2.fromOffset(120, 44), true, 160
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	label.FontFace = Kit.Strong
	label.TextSize = if crit then 34 else 24
	label.Text = tostring(amount) .. (if crit then "!" else "")
	label.TextColor3 = if onPlayer
		then Color3.fromRGB(230, 88, 62)
		elseif crit then Color3.fromRGB(255, 196, 84)
		else Color3.fromRGB(250, 240, 222)
	label.TextStrokeTransparency = 0.45
	label.Parent, gui.Parent, anchor.Parent = gui, anchor, workspace
	TweenService:Create(
		anchor,
		TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = anchor.Position + Vector3.new(0, 3.5, 0) }
	):Play()
	TweenService:Create(
		label,
		TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	):Play()
	Debris:AddItem(anchor, 0.9)
end

local function bind(name: string, title: string, press: () -> (), release: (() -> ())?, ...: any)
	ContextActionService:BindAction(name, function(_, state)
		if state == Enum.UserInputState.Begin and not Kit.isModal() then
			press()
		elseif release and (state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel) then
			release()
		end
		return Enum.ContextActionResult.Pass
	end, false, ...)
	Pads.add(name, title, function(down)
		if down then
			press()
		elseif release then
			release()
		end
	end)
end

function Combat.start()
	Net.on("State", function(state)
		profile = state
	end)
	Net.on("Telegraph", telegraph)
	Net.on("Shot", arrow)
	Net.on("Hit", function(at: Vector3, amount: number, crit: boolean, onPlayer: boolean)
		number(at, amount, crit, onPlayer)
		Sound.play(if crit then "shatter" else "hit", { at = at, reach = 130, volume = 1.1 })
		if onPlayer then
			Shake.add(math.clamp(amount / 60, 0.2, 0.6))
		end
	end)
	bind("Attack", "Strike", swing, nil, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
	bind("Shoot", "Bow", shoot, nil, Enum.KeyCode.R, Enum.KeyCode.ButtonL2)
	bind("Dodge", "Dodge", dodge, nil, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)
	bind("Block", "Block", function()
		Net.fire("Block", true)
	end, function()
		Net.fire("Block", false)
	end, Enum.KeyCode.F, Enum.KeyCode.ButtonL1)
end

return Combat
