--!strict
-- Modal windows: one open at a time over a dimmed backdrop (click it to close),
-- smooth scale + fade in, a header with the section icon and colour, and a round
-- close button.

local TweenService = game:GetService("TweenService")

local Components = require(script.Parent.Components)
local Theme = require(script.Parent.Theme)

export type Window = {
	name: string,
	frame: Frame,
	content: Frame,
	onOpen: (() -> ())?,
}

local Windows = {}

local registry: { [string]: Window } = {}
local current: Window? = nil
local backdrop: TextButton? = nil

local function getBackdrop(): TextButton
	if backdrop then
		return backdrop
	end
	local b = Instance.new("TextButton")
	b.Name = "WindowBackdrop"
	b.Text = ""
	b.AutoButtonColor = false
	b.Size = UDim2.fromScale(3, 3)
	b.Position = UDim2.fromScale(-1, -1)
	b.BackgroundColor3 = Color3.new(0, 0, 0)
	b.BackgroundTransparency = 1
	b.Visible = false
	b.ZIndex = 8
	b.Activated:Connect(function()
		Windows.close()
	end)
	b.Parent = Components.screen()
	backdrop = b
	return b
end

-- Creates a window. `content` is a padded frame to fill. `icon` is an emoji/glyph.
function Windows.create(name: string, title: string, color: Color3, icon: string?): Window
	local gui = Components.screen()
	local frame = Instance.new("Frame")
	frame.Name = name .. "Window"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.52)
	frame.Size = UDim2.fromScale(0.64, 0.76)
	frame.BackgroundColor3 = Theme.Surface
	frame.Visible = false
	frame.ZIndex = 10
	Components.corner(frame, Theme.CornerLarge)
	Components.stroke(frame, Theme.shade(color, 0.2), 2)
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1.5
	ratio.Parent = frame
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MaxSize = Vector2.new(940, 640)
	sizeLimit.Parent = frame
	Instance.new("UIScale").Parent = frame

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.fromScale(1, 0.12)
	header.BackgroundColor3 = color
	Components.corner(header, Theme.CornerLarge)
	Components.sheen(header, 0.2)
	header.Parent = frame
	-- square off the header's lower corners
	local skirt = Instance.new("Frame")
	skirt.Size = UDim2.fromScale(1, 0.4)
	skirt.Position = UDim2.fromScale(0, 0.6)
	skirt.BackgroundColor3 = Theme.shade(color, 0.12)
	skirt.BorderSizePixel = 0
	skirt.Parent = header
	if icon then
		Components.icon(
			header,
			icon,
			Theme.shade(color, 0.25),
			UDim2.fromScale(0.74, 0.74),
			UDim2.fromScale(0.015, 0.13)
		).ZIndex =
			2
	end
	Components.text({
		text = title,
		size = UDim2.fromScale(0.7, 0.62),
		position = UDim2.fromScale(if icon then 0.085 else 0.03, 0.19),
		align = Enum.TextXAlignment.Left,
		strokeColor = Theme.shade(color, 0.5),
		maxTextSize = 36,
		parent = header,
	}).ZIndex =
		2
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AutoButtonColor = false
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.fromScale(0.985, 0.5)
	close.Size = UDim2.fromScale(0.72, 0.72)
	close.SizeConstraint = Enum.SizeConstraint.RelativeYY
	close.BackgroundColor3 = Theme.White
	close.BackgroundTransparency = 0.1
	close.Text = "X"
	close.Font = Theme.TitleFont
	close.TextScaled = true
	close.TextColor3 = Theme.shade(color, 0.35)
	close.ZIndex = 2
	Components.corner(close, UDim.new(1, 0))
	Components.padding(close, 6)
	Components.squish(close)
	close.Activated:Connect(function()
		Windows.close()
	end)
	close.Parent = header

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Position = UDim2.fromScale(0, 0.12)
	content.Size = UDim2.fromScale(1, 0.88)
	Components.padding(content, 14)
	content.Parent = frame

	frame.Parent = gui
	local window: Window = { name = name, frame = frame, content = content, onOpen = nil }
	registry[name] = window
	return window
end

function Windows.open(name: string)
	local window = registry[name]
	if not window then
		return
	end
	if current and current ~= window then
		current.frame.Visible = false
	end
	current = window
	local b = getBackdrop()
	b.Visible = true
	TweenService:Create(b, Theme.Smooth, { BackgroundTransparency = 0.55 }):Play()
	-- on phones the window takes (almost) the whole screen
	local compact = Components.isCompact()
	window.frame.Size = if compact then UDim2.fromScale(1.2, 0.86) else UDim2.fromScale(0.64, 0.76)
	window.frame.Position = UDim2.fromScale(0.5, if compact then 0.53 else 0.52)
	local scale = window.frame:FindFirstChildOfClass("UIScale") :: UIScale
	scale.Scale = 0.9
	window.frame.Visible = true
	TweenService:Create(scale, Theme.Bouncy, { Scale = 1 }):Play()
	if window.onOpen then
		window.onOpen()
	end
end

function Windows.close()
	if current then
		current.frame.Visible = false
		current = nil
	end
	local b = backdrop
	if b then
		b.BackgroundTransparency = 1
		b.Visible = false
	end
end

function Windows.toggle(name: string)
	if current and current.name == name then
		Windows.close()
	else
		Windows.open(name)
	end
end

function Windows.isOpen(name: string): boolean
	return current ~= nil and current.name == name
end

return Windows
