--!strict
-- The look of every panel: paper, ink, one rust accent. Sizes are designed for
-- a 1280 x 720 screen and scaled as a whole.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Sound = require(script.Parent.Parent.Sound)

local Kit = {
	Paper = Color3.fromRGB(244, 236, 218),
	Shade = Color3.fromRGB(232, 221, 198),
	Line = Color3.fromRGB(204, 188, 160),
	Ink = Color3.fromRGB(47, 40, 45),
	Soft = Color3.fromRGB(118, 100, 92),
	Rust = Color3.fromRGB(170, 74, 44),
	Gold = Color3.fromRGB(200, 142, 44),
	Title = Font.new("rbxasset://fonts/families/Balthazar.json"),
	Body = Font.new("rbxasset://fonts/families/Merriweather.json"),
	Strong = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold),
	Rarity = {
		Color3.fromRGB(150, 136, 120),
		Color3.fromRGB(96, 140, 112),
		Color3.fromRGB(52, 122, 134),
		Color3.fromRGB(134, 70, 112),
		Color3.fromRGB(204, 132, 32),
	},
}

local FAST = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
Kit.Open = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local modals: { [string]: boolean } = {}
local listeners: { () -> () } = {}

-- While a panel is open, clicks belong to it and prompts stay away.
function Kit.setModal(name: string, on: boolean)
	modals[name] = if on then true else nil
	ProximityPromptService.Enabled = next(modals) == nil
	for _, listener in listeners do
		listener()
	end
end

function Kit.onModal(listener: () -> ())
	table.insert(listeners, listener)
end

function Kit.isModal(): boolean
	return next(modals) ~= nil
end

function Kit.make(class: string, props: { [string]: any }, children: { Instance }?): any
	local object = Instance.new(class)
	local parent = props.Parent
	for key, value in props do
		if key ~= "Parent" then
			(object :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = object
	end
	object.Parent = parent
	return object
end

function Kit.round(radius: number): UICorner
	return Kit.make("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Kit.pad(x: number, y: number): UIPadding
	return Kit.make("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y),
		PaddingBottom = UDim.new(0, y),
	})
end

function Kit.list(gap: number, horizontal: boolean?): UIListLayout
	return Kit.make("UIListLayout", {
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
	})
end

function Kit.text(props: { [string]: any }): TextLabel
	local base = {
		BackgroundTransparency = 1,
		FontFace = Kit.Body,
		TextSize = 16,
		TextColor3 = Kit.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
	}
	for key, value in props do
		(base :: any)[key] = value
	end
	return Kit.make("TextLabel", base)
end

-- A ScreenGui whose contents scale with the screen. Parent things to `root`.
function Kit.screen(name: string, order: number): (ScreenGui, Frame)
	local gui = Kit.make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = order,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local scale = Kit.make("UIScale", {})
	local root = Kit.make("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		Parent = gui,
	}, { scale })
	local function fit()
		local size = gui.AbsoluteSize
		if size.X > 0 and size.Y > 0 then
			local s = math.clamp(math.min(size.X / 1280, size.Y / 660), 0.7, 1.5)
			scale.Scale = s
			root.Size = UDim2.fromOffset(size.X / s, size.Y / s)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	fit()
	return gui, root
end

export type ButtonOptions = {
	primary: boolean?,
	enabled: boolean?,
	size: UDim2?,
	order: number?,
	left: boolean?,
}

function Kit.button(label: string, options: ButtonOptions, press: () -> ()): TextButton
	local enabled = options.enabled ~= false
	local rest = if options.primary then Kit.Rust else Kit.Shade
	local over = if options.primary then Color3.fromRGB(192, 88, 54) else Kit.Line
	local scale = Kit.make("UIScale", {})
	local button: TextButton = Kit.make("TextButton", {
		AutoButtonColor = false,
		Active = true,
		Selectable = enabled,
		LayoutOrder = options.order or 0,
		Size = options.size or UDim2.fromOffset(150, 42),
		BackgroundColor3 = rest,
		BackgroundTransparency = if enabled then 0 else 0.55,
		FontFace = Kit.Strong,
		TextSize = 15,
		TextWrapped = true,
		TextXAlignment = if options.left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
		TextColor3 = if options.primary then Kit.Paper else Kit.Ink,
		TextTransparency = if enabled then 0 else 0.45,
		Text = label,
	}, { Kit.round(5), Kit.pad(14, 6), scale })
	if enabled then
		local function tint(color: Color3)
			TweenService:Create(button, FAST, { BackgroundColor3 = color }):Play()
		end
		button.MouseEnter:Connect(function()
			tint(over)
		end)
		button.MouseLeave:Connect(function()
			tint(rest)
		end)
		button.MouseButton1Down:Connect(function()
			TweenService:Create(scale, FAST, { Scale = 0.96 }):Play()
			Sound.play("click", { volume = 0.5, ui = true })
		end)
		button.MouseButton1Up:Connect(function()
			TweenService:Create(scale, FAST, { Scale = 1 }):Play()
		end)
		button.Activated:Connect(press)
	end
	return button
end

-- Pads need something selected to move from.
function Kit.focus(object: GuiObject?)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = object
	end
end

return Kit
