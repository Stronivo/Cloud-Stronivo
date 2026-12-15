--!strict
-- Treadmill in your own base. Step onto the belt and you start running in place on
-- your own: the character is held on the belt facing forward, the run animation
-- plays, the belt scrolls and a speed panel appears. Jump, or walk sideways or
-- backwards, to step off. Speed itself is granted by the server (SpeedService),
-- which checks the character's position independently.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Format"))
local Treadmills = require(Shared:WaitForChild("Config"):WaitForChild("Treadmills"))

local State = require(script.Parent.Parent.State)
local Components = require(script.Parent.Parent.UI.Components)
local Theme = require(script.Parent.Parent.UI.Theme)

local TreadmillController = {}

local player = Players.LocalPlayer

local BELT_SCROLL = 9 -- studs/s the belt stripes move
local RUN_ANIM_SPEED = 1.3
local FALLBACK_RUN = {
	[Enum.HumanoidRigType.R15] = "rbxassetid://913376220",
	[Enum.HumanoidRigType.R6] = "rbxassetid://180426354",
}

type Session = {
	humanoid: Humanoid,
	root: BasePart,
	align: AlignPosition,
	orient: AlignOrientation,
	anchor: Attachment,
	track: AnimationTrack?,
	autoRotate: boolean,
	-- Movement keys only count as "step off" once the player has let go of them
	-- after getting on (you usually walk onto the belt still holding a key).
	armed: boolean,
}

local session: Session? = nil
local mustLeave = false -- after stepping off, wait until the player is clear of the belt
local idleOnBelt = 0 -- seconds stood still on the belt after stepping off
-- Standing still on the belt this long resumes running (the server trains you
-- whenever you are on the belt, so the animation must not lag behind it).
local RESUME_AFTER = 0.6

local panel: Frame
local rateLabel: TextLabel
local totalLabel: TextLabel

---------------------------------------------------------------------------
-- Map lookups

local function plotModel(index: unknown): Model?
	if type(index) ~= "number" then
		return nil
	end
	local map = workspace:FindFirstChild("PapaMap")
	local plots = map and map:FindFirstChild("Plots")
	local model = plots and plots:FindFirstChild("Plot" .. index)
	return if model and model:IsA("Model") then model else nil
end

local function trainingPart(model: Model?, name: string): BasePart?
	local room = model and model:FindFirstChild("TrainingRoom")
	local part = room and room:FindFirstChild(name)
	return if part and part:IsA("BasePart") then part else nil
end

local function inZone(zone: BasePart, position: Vector3): boolean
	local p = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size / 2
	return math.abs(p.X) <= half.X
		and math.abs(p.Z) <= half.Z
		and p.Y >= -half.Y - 1
		and p.Y <= half.Y
end

---------------------------------------------------------------------------
-- Speed readout

local function ratePerSecond(): number
	local state = State.current
	if not state then
		return 0
	end
	local def = Treadmills.get(state.treadmillTier) or Treadmills.get(1)
	local base = if def then def.speedPerTick else 0
	return base * Economy.speedMultiplier(state.rebirths)
end

local function currentSpeed(): number
	local value = player:GetAttribute("Speed")
	return if type(value) == "number" then value else 0
end

local function setScreen(text: string)
	local screen = trainingPart(plotModel(player:GetAttribute("PlotIndex")), "SpeedScreen")
	local label = screen and screen:FindFirstChildWhichIsA("TextLabel", true)
	if label then
		label.Text = text
	end
end

local function refreshReadout()
	local rate = Format.short(ratePerSecond())
	local total = Format.short(currentSpeed())
	rateLabel.Text = "TRAINING  +" .. rate .. " Speed/s"
	totalLabel.Text = "Speed " .. total
	if session then
		setScreen("+" .. rate .. "/s\n" .. total)
	else
		setScreen("SPEED\n" .. total)
	end
end

local function showPanel(visible: boolean)
	local scale = panel:FindFirstChildOfClass("UIScale") :: UIScale
	if visible then
		panel.Visible = true
		scale.Scale = 0.6
		TweenService:Create(scale, Theme.Bouncy, { Scale = 1 }):Play()
	else
		panel.Visible = false
	end
end

---------------------------------------------------------------------------
-- Running in place

local function stop()
	local s = session
	if not s then
		return
	end
	session = nil
	mustLeave = true
	idleOnBelt = 0
	s.align:Destroy()
	s.orient:Destroy()
	s.anchor:Destroy()
	if s.track then
		s.track:Stop(0.2)
	end
	s.humanoid.AutoRotate = s.autoRotate
	showPanel(false)
	refreshReadout()
end

local function runAnimation(humanoid: Humanoid, character: Model): AnimationTrack?
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	local animate = character:FindFirstChild("Animate")
	local run = animate and animate:FindFirstChild("run")
	local found = run and run:FindFirstChildOfClass("Animation")
	local animation: Animation
	if found then
		animation = found
	else
		animation = Instance.new("Animation")
		animation.AnimationId = FALLBACK_RUN[humanoid.RigType]
			or FALLBACK_RUN[Enum.HumanoidRigType.R15]
	end
	local ok, track = pcall(function()
		return animator:LoadAnimation(animation)
	end)
	if not ok or not track then
		return nil
	end
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = true
	track:Play(0.2)
	track:AdjustSpeed(RUN_ANIM_SPEED)
	return track
end

local function start(zone: BasePart, humanoid: Humanoid, root: BasePart, character: Model)
	local forward = zone.CFrame.LookVector
	local hold = Vector3.new(zone.Position.X, root.Position.Y, zone.Position.Z)

	local anchor = Instance.new("Attachment")
	anchor.Name = "TreadmillAnchor"
	anchor.Parent = root

	local align = Instance.new("AlignPosition")
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = anchor
	align.Position = hold
	-- Horizontal hold only: gravity keeps the feet on the belt.
	align.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	align.ForceRelativeTo = Enum.ActuatorRelativeTo.World
	align.MaxAxesForce = Vector3.new(200000, 0, 200000)
	align.MaxVelocity = 40
	align.Responsiveness = 35
	align.Parent = root

	local orient = Instance.new("AlignOrientation")
	orient.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orient.Attachment0 = anchor
	orient.CFrame = CFrame.lookAt(Vector3.zero, forward)
	orient.MaxTorque = 200000
	orient.Responsiveness = 40
	orient.Parent = root

	session = {
		humanoid = humanoid,
		root = root,
		align = align,
		orient = orient,
		anchor = anchor,
		track = runAnimation(humanoid, character),
		autoRotate = humanoid.AutoRotate,
		armed = humanoid.MoveDirection.Magnitude < 0.1,
	}
	humanoid.AutoRotate = false
	showPanel(true)
	refreshReadout()
end

-- Any movement input that is not "keep running forward" steps you off the belt.
local function wantsToLeave(zone: BasePart, humanoid: Humanoid): boolean
	local move = humanoid.MoveDirection
	if move.Magnitude < 0.1 then
		return false
	end
	return move.Unit:Dot(zone.CFrame.LookVector) < 0.5
end

local function step(dt: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local zone = trainingPart(plotModel(player:GetAttribute("PlotIndex")), "TrainingZone")
	if not character or not humanoid or not root or not root:IsA("BasePart") or not zone then
		stop()
		return
	end
	local inside = inZone(zone, root.Position)
	local s = session
	if s then
		if not s.armed and humanoid.MoveDirection.Magnitude < 0.1 then
			s.armed = true
		end
		if humanoid.Health <= 0 or not inside or (s.armed and wantsToLeave(zone, humanoid)) then
			stop()
		end
	elseif inside then
		-- Only start on the ground, or the hold would freeze you mid-jump.
		local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
		if mustLeave then
			idleOnBelt = if grounded and humanoid.MoveDirection.Magnitude < 0.1
				then idleOnBelt + dt
				else 0
			if idleOnBelt >= RESUME_AFTER then
				mustLeave = false
			end
		end
		if not mustLeave and grounded and humanoid.Health > 0 and not humanoid.Sit then
			start(zone, humanoid, root, character)
		end
	else
		mustLeave = false
		idleOnBelt = 0
	end
end

-- Belts scroll for every player who is training (attribute set by the server),
-- and for yourself immediately while running.
local function scrollBelts(dt: number)
	for _, other in Players:GetPlayers() do
		local running = if other == player
			then session ~= nil
			else other:GetAttribute("Training") == true
		if running then
			local belt = trainingPart(plotModel(other:GetAttribute("PlotIndex")), "Belt")
			local stripes = belt and belt:FindFirstChild("BeltStripes")
			if stripes and stripes:IsA("Texture") then
				stripes.OffsetStudsV = (stripes.OffsetStudsV + BELT_SCROLL * dt)
					% stripes.StudsPerTileV
			end
		end
	end
end

---------------------------------------------------------------------------

function TreadmillController.init(_self: any)
	local gui = Components.screen()
	panel = Instance.new("Frame")
	panel.Name = "TrainingPanel"
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.fromScale(0.5, 0.97)
	panel.Size = UDim2.fromScale(0.3, 0.09)
	panel.BackgroundColor3 = Theme.Brown
	panel.BackgroundTransparency = 0.1
	panel.Visible = false
	Components.corner(panel)
	Components.stroke(panel, Theme.Gold, 3)
	Instance.new("UIScale").Parent = panel
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MinSize = Vector2.new(220, 52)
	sizeLimit.Parent = panel
	rateLabel = Components.text({
		text = "TRAINING",
		size = UDim2.fromScale(0.92, 0.55),
		position = UDim2.fromScale(0.04, 0.06),
		color = Theme.Gold,
		maxTextSize = 30,
		parent = panel,
	})
	totalLabel = Components.text({
		text = "",
		size = UDim2.fromScale(0.92, 0.34),
		position = UDim2.fromScale(0.04, 0.6),
		color = Theme.Cream,
		font = Theme.BodyFont,
		maxTextSize = 20,
		parent = panel,
	})
	panel.Parent = gui
end

function TreadmillController.start(_self: any)
	UserInputService.JumpRequest:Connect(function()
		if session then
			stop()
		end
	end)
	player.CharacterRemoving:Connect(function()
		stop()
		mustLeave = false
	end)
	player:GetAttributeChangedSignal("Speed"):Connect(refreshReadout)
	State.observe(function()
		refreshReadout()
	end)
	RunService.Heartbeat:Connect(function(dt)
		step(dt)
		scrollBelts(dt)
	end)
end

return TreadmillController
