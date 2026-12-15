--!strict
-- Reusable UI building blocks (all code-built, scale-based, phone-friendly).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local Components = {}

local screenGui: ScreenGui? = nil

-- The single ScreenGui every controller draws into.
function Components.screen(): ScreenGui
	if screenGui then
		return screenGui
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "PapaGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local scale = Instance.new("UIScale")
	scale.Name = "AutoScale"
	scale.Parent = gui
	local function rescale()
		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		scale.Scale = math.clamp(math.min(viewport.X / 1280, viewport.Y / 720) * 1.15, 0.6, 1.25)
	end
	rescale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	screenGui = gui
	return gui
end

function Components.corner(parent: GuiObject, radius: UDim?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = radius or Theme.Corner
	c.Parent = parent
	return c
end

function Components.stroke(parent: GuiObject, color: Color3?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Brown
	s.Thickness = thickness or Theme.StrokeThickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function Components.padding(parent: GuiObject, pixels: number)
	local p = Instance.new("UIPadding")
	local u = UDim.new(0, pixels)
	p.PaddingTop = u
	p.PaddingBottom = u
	p.PaddingLeft = u
	p.PaddingRight = u
	p.Parent = parent
end

export type TextProps = {
	text: string,
	size: UDim2,
	position: UDim2?,
	color: Color3?,
	font: Enum.Font?,
	align: Enum.TextXAlignment?,
	maxTextSize: number?,
	parent: Instance?,
	strokeColor: Color3?,
}

function Components.text(props: TextProps): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = props.size
	l.Position = props.position or UDim2.new()
	l.BackgroundTransparency = 1
	l.Text = props.text
	l.Font = props.font or Theme.TitleFont
	l.TextColor3 = props.color or Theme.White
	l.TextScaled = true
	l.TextWrapped = true
	l.TextXAlignment = props.align or Enum.TextXAlignment.Center
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = props.maxTextSize or 40
	constraint.Parent = l
	if props.strokeColor then
		local s = Instance.new("UIStroke")
		s.Color = props.strokeColor
		s.Thickness = 2
		s.Parent = l
	end
	l.Parent = props.parent
	return l
end

-- Squishy button with hover / press / disabled states.
function Components.button(
	text: string,
	color: Color3,
	onClick: () -> (),
	parent: Instance?
): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.BackgroundColor3 = color
	b.Text = text
	b.Font = Theme.TitleFont
	b.TextColor3 = Theme.White
	b.TextScaled = true
	b.Size = UDim2.fromScale(1, 1)
	Components.corner(b)
	Components.stroke(b)
	local textStroke = Instance.new("UIStroke")
	textStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	textStroke.Color = Theme.Brown
	textStroke.Thickness = 2
	textStroke.Parent = b
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = 30
	constraint.Parent = b
	Components.padding(b, 6)
	local scale = Instance.new("UIScale")
	scale.Parent = b

	b.MouseEnter:Connect(function()
		TweenService:Create(scale, Theme.Fast, { Scale = 1.06 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(scale, Theme.Fast, { Scale = 1 }):Play()
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, Theme.Fast, { Scale = 0.92 }):Play()
	end)
	b.Activated:Connect(function()
		if b:GetAttribute("Disabled") then
			return
		end
		TweenService:Create(scale, Theme.Bouncy, { Scale = 1 }):Play()
		local sounds = require(script.Parent.Parent.Controllers.SoundController) :: any
		sounds.play("Click")
		onClick()
	end)
	b.Parent = parent
	return b
end

function Components.setDisabled(button: TextButton, disabled: boolean, enabledColor: Color3)
	button:SetAttribute("Disabled", disabled)
	button.BackgroundColor3 = if disabled then Theme.Grey else enabledColor
end

function Components.pop(object: GuiObject)
	local scale = object:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = object
	end
	local s = scale :: UIScale
	s.Scale = 1.15
	TweenService:Create(s, Theme.Bouncy, { Scale = 1 }):Play()
end

-- Horizontal progress bar. Returns the frame and a setter (0..1).
function Components.progressBar(parent: Instance, color: Color3): (Frame, (number) -> ())
	local back = Instance.new("Frame")
	back.BackgroundColor3 = Theme.Brown
	back.Size = UDim2.fromScale(1, 1)
	Components.corner(back, UDim.new(1, 0))
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = color
	fill.Size = UDim2.fromScale(0, 1)
	Components.corner(fill, UDim.new(1, 0))
	fill.Parent = back
	back.Parent = parent
	return back,
		function(alpha: number)
			fill.Size = UDim2.fromScale(math.clamp(alpha, 0, 1), 1)
		end
end

return Components
