--!strict
-- Reusable UI building blocks (all code-built, scale-based, phone-friendly).
-- Look: dark glass for the HUD, light cards in windows, gradient buttons with a thin
-- darker rim, Builder Sans text. See docs/UI_DESIGN_SYSTEM.md.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local Components = {}

local screenGui: ScreenGui? = nil

-- The single ScreenGui every controller draws into. A UIScale keeps the layout
-- readable from phones (scaled down, min 0.75) to large monitors.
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
		-- phones stay at 0.75 or more so touch targets keep about 50 px
		scale.Scale = math.clamp(math.min(viewport.X / 1280, viewport.Y / 720) * 1.1, 0.75, 1.25)
	end
	rescale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	screenGui = gui
	return gui
end

-- True on small touch screens (phones): HUD elements get bigger touch targets.
function Components.isCompact(): boolean
	local camera = workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return viewport.Y < 500
end

function Components.corner(parent: GuiObject, radius: UDim?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = radius or Theme.Corner
	c.Parent = parent
	return c
end

function Components.stroke(
	parent: GuiObject,
	color: Color3?,
	thickness: number?,
	transparency: number?
): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Line
	s.Thickness = thickness or Theme.StrokeThickness
	s.Transparency = transparency or 0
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

-- Vertical gradient that makes a flat colour read as lit from above.
function Components.sheen(parent: GuiObject, strength: number?)
	local k = strength or 0.18
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1 - k, 1 - k, 1 - k))
	g.Rotation = 90
	g.Parent = parent
end

-- Dark translucent HUD surface with a faint light rim.
function Components.glass(frame: GuiObject, radius: UDim?)
	frame.BackgroundColor3 = Theme.Ink
	frame.BackgroundTransparency = Theme.GlassTransparency
	Components.corner(frame, radius)
	Components.stroke(frame, Color3.new(1, 1, 1), 1, 0.85)
end

-- Soft drop shadow behind a frame (a blurred-looking dark copy, offset down).
function Components.shadow(frame: GuiObject, radius: UDim?)
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.AnchorPoint = frame.AnchorPoint
	shadow.Position = frame.Position + UDim2.fromOffset(0, 6)
	shadow.Size = frame.Size
	shadow.BackgroundColor3 = Color3.new(0, 0, 0)
	shadow.BackgroundTransparency = 0.72
	shadow.ZIndex = frame.ZIndex - 1
	shadow.Visible = frame.Visible
	Components.corner(shadow, radius)
	shadow.Parent = frame.Parent
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		shadow.Visible = frame.Visible
	end)
	return shadow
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
		s.Thickness = 1.5
		s.Transparency = 0.35
		s.Parent = l
	end
	l.Parent = props.parent
	return l
end

-- Round icon badge (emoji or glyph on a coloured disc).
function Components.icon(
	parent: Instance,
	glyph: string,
	color: Color3,
	size: UDim2,
	position: UDim2?
): Frame
	local badge = Instance.new("Frame")
	badge.Name = "Icon"
	badge.Size = size
	badge.Position = position or UDim2.new()
	badge.SizeConstraint = Enum.SizeConstraint.RelativeYY
	badge.BackgroundColor3 = color
	Components.corner(badge, UDim.new(1, 0))
	Components.sheen(badge, 0.22)
	Components.stroke(badge, Theme.shade(color, 0.35), 1.5)
	local label = Components.text({
		text = glyph,
		size = UDim2.fromScale(0.72, 0.72),
		position = UDim2.fromScale(0.14, 0.14),
		color = Theme.White,
		maxTextSize = 60,
		parent = badge,
	})
	label.Name = "Glyph"
	badge.Parent = parent
	return badge
end

-- Hover / press feedback for any GuiButton (scale based, so layouts never shift).
function Components.squish(button: GuiButton)
	local scale = button:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = button
	button.MouseEnter:Connect(function()
		TweenService:Create(scale, Theme.Fast, { Scale = 1.05 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(scale, Theme.Fast, { Scale = 1 }):Play()
	end)
	button.MouseButton1Down:Connect(function()
		TweenService:Create(scale, Theme.Fast, { Scale = 0.94 }):Play()
	end)
	button.MouseButton1Up:Connect(function()
		TweenService:Create(scale, Theme.Bouncy, { Scale = 1 }):Play()
	end)
end

local function clickSound()
	local sounds = require(script.Parent.Parent.Controllers.SoundController) :: any
	sounds.play("Click")
end

-- Gradient button with a darker rim, hover / press / disabled states.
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
	Components.sheen(b)
	local rim = Components.stroke(b, Theme.shade(color, 0.35), 2)
	rim.Name = "Rim"
	local textStroke = Instance.new("UIStroke")
	textStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	textStroke.Color = Color3.new(0, 0, 0)
	textStroke.Transparency = 0.7
	textStroke.Thickness = 1.5
	textStroke.Parent = b
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = 28
	constraint.Parent = b
	Components.padding(b, 6)
	Components.squish(b)
	b.Activated:Connect(function()
		if b:GetAttribute("Disabled") then
			return
		end
		clickSound()
		onClick()
	end)
	b.Parent = parent
	return b
end

function Components.setDisabled(button: TextButton, disabled: boolean, enabledColor: Color3)
	button:SetAttribute("Disabled", disabled)
	local color = if disabled then Theme.Grey else enabledColor
	button.BackgroundColor3 = color
	button.TextTransparency = if disabled then 0.25 else 0
	local rim = button:FindFirstChild("Rim")
	if rim and rim:IsA("UIStroke") then
		rim.Color = Theme.shade(color, 0.35)
	end
end

-- Pill-shaped toggle chip (filters, tabs). Returns the button and a setter.
function Components.chip(
	parent: Instance,
	text: string,
	color: Color3,
	onClick: () -> ()
): (TextButton, (boolean) -> ())
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.Text = text
	b.Font = Theme.BoldFont
	b.TextScaled = true
	b.BackgroundColor3 = Theme.Card
	b.TextColor3 = Theme.Text
	Components.corner(b, UDim.new(1, 0))
	local stroke = Components.stroke(b, Theme.Line, 1.5)
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = 18
	constraint.Parent = b
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = b
	Components.squish(b)
	b.Activated:Connect(function()
		clickSound()
		onClick()
	end)
	b.Parent = parent
	local function set(active: boolean)
		b.BackgroundColor3 = if active then color else Theme.Card
		b.TextColor3 = if active then Theme.White else Theme.Text
		stroke.Color = if active then Theme.shade(color, 0.3) else Theme.Line
	end
	return b, set
end

function Components.pop(object: GuiObject)
	local scale = object:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = object
	end
	local s = scale :: UIScale
	s.Scale = 1.12
	TweenService:Create(s, Theme.Bouncy, { Scale = 1 }):Play()
end

-- Horizontal progress bar. Returns the frame and a setter (0..1).
function Components.progressBar(parent: Instance, color: Color3): (Frame, (number) -> ())
	local back = Instance.new("Frame")
	back.BackgroundColor3 = Theme.Line
	back.Size = UDim2.fromScale(1, 1)
	Components.corner(back, UDim.new(1, 0))
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = color
	fill.Size = UDim2.fromScale(0, 1)
	Components.corner(fill, UDim.new(1, 0))
	Components.sheen(fill, 0.2)
	fill.Parent = back
	back.Parent = parent
	return back,
		function(alpha: number)
			TweenService
				:Create(fill, Theme.Smooth, { Size = UDim2.fromScale(math.clamp(alpha, 0, 1), 1) })
				:Play()
		end
end

return Components
