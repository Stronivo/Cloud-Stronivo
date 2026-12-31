--!strict
-- Round buttons for touch screens, in an arc around the engine's jump button.
-- Everything else in the game is reached by key or gamepad through its own binding.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)

local Pads = {}

-- Where each button sits: degrees (0 right, 90 up), distance and size, both in
-- jump button widths.
local SLOTS: { [string]: { number } } = {
	Attack = { 180, 1.42, 1.12 },
	Dodge = { 135, 1.36, 0.84 },
	Descend = { 135, 1.36, 0.84 },
	Shoot = { 90, 1.32, 0.84 },
	Block = { 160, 2.38, 0.84 },
	Sprint = { 127, 2.28, 0.84 },
	Whistle = { 103, 2.34, 0.84 },
	NextMount = { 146, 3.2, 0.78 },
	Roll = { 146, 3.2, 0.78 },
}
local FAST = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

type Pad = { button: TextButton, slot: { number }, shown: boolean, drop: () -> () }

local pads: { [string]: Pad } = {}
local gui: ScreenGui? = nil
local root: Frame? = nil
local jump: GuiObject? = nil

local function refresh()
	local frame = root
	if not frame then
		return
	end
	local on = UserInputService.PreferredInput == Enum.PreferredInput.Touch and not Kit.isModal()
	frame.Visible = on
	for _, pad in pads do
		local shown = on and pad.shown
		pad.button.Visible = shown
		if not shown then
			pad.drop()
		end
	end
end

local function layout()
	local screen = gui
	if not screen then
		return
	end
	local size = screen.AbsoluteSize
	local wide = if math.min(size.X, size.Y) <= 500 then 70 else 120
	local centre = Vector2.new(size.X - wide * 0.86, size.Y - wide * 0.8)
	if jump and jump.AbsoluteSize.X > 0 then
		wide = jump.AbsoluteSize.X
		centre = jump.AbsolutePosition + jump.AbsoluteSize / 2 - screen.AbsolutePosition
	end
	for _, pad in pads do
		local angle, reach = math.rad(pad.slot[1]), pad.slot[2] * wide
		local across = pad.slot[3] * wide
		pad.button.Position =
			UDim2.fromOffset(centre.X + math.cos(angle) * reach, centre.Y - math.sin(angle) * reach)
		pad.button.Size = UDim2.fromOffset(across, across)
		pad.button.TextSize = math.clamp(across * 0.21, 12, 20)
	end
end

local function open(): Frame
	if root then
		return root
	end
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local screen: ScreenGui = Kit.make("ScreenGui", {
		Name = "Pads",
		ResetOnSpawn = false,
		DisplayOrder = 4,
		Enabled = false, -- the menu turns it on with the rest of the HUD
		Parent = playerGui,
	})
	local frame: Frame = Kit.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = screen,
	})
	gui, root = screen, frame
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
	Kit.onModal(refresh)
	local function watch(object: Instance)
		if object.Name == "JumpButton" and object:IsA("GuiObject") then
			jump = object
			object:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
			object:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
			layout()
		end
	end
	playerGui.DescendantAdded:Connect(watch)
	for _, object in playerGui:GetDescendants() do
		watch(object)
	end
	return frame
end

-- `press` is told when the finger lands and when it lifts. With `sticky` one tap
-- turns it on and the next turns it off, for things held while steering.
function Pads.add(name: string, title: string, press: (boolean) -> (), sticky: boolean?)
	local frame = open()
	local scale = Kit.make("UIScale", {})
	local button: TextButton = Kit.make("TextButton", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		Selectable = false,
		BackgroundColor3 = Kit.Paper,
		BackgroundTransparency = 0.22,
		FontFace = Kit.Strong,
		TextColor3 = Kit.Ink,
		Text = title,
		Parent = frame,
	}, {
		Kit.make("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Kit.make("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Kit.Gold,
			Thickness = 1.5,
		}),
		scale,
	})
	local finger: InputObject? = nil
	local down = false
	local function set(on: boolean)
		if down == on then
			return
		end
		down = on
		button.BackgroundColor3 = if on then Kit.Rust else Kit.Paper
		button.TextColor3 = if on then Kit.Paper else Kit.Ink
		TweenService:Create(scale, FAST, { Scale = if on then 0.93 else 1 }):Play()
		press(on)
	end
	button.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if input.UserInputState ~= Enum.UserInputState.Begin then
			return -- a finger sliding in from elsewhere
		end
		if sticky then
			set(not down)
		elseif not finger then
			finger = input
			set(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if finger and input == finger then
			finger = nil
			set(false)
		end
	end)
	pads[name] = {
		button = button,
		slot = assert(SLOTS[name], "no place for this button"),
		shown = true,
		drop = function()
			finger = nil
			set(false)
		end,
	}
	layout()
	refresh()
end

function Pads.show(name: string, on: boolean)
	local pad = pads[name]
	if pad and pad.shown ~= on then
		pad.shown = on
		refresh()
	end
end

return Pads
