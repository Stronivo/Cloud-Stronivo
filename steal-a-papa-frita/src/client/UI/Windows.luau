--!strict
-- Modal windows: one open at a time, pop-in animation, close button.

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

-- Creates a window. `content` is a padded frame to fill.
function Windows.create(name: string, title: string, color: Color3): Window
	local gui = Components.screen()
	local frame = Instance.new("Frame")
	frame.Name = name .. "Window"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.52)
	frame.Size = UDim2.fromScale(0.6, 0.7)
	frame.BackgroundColor3 = Theme.Cream
	frame.Visible = false
	frame.ZIndex = 10
	Components.corner(frame, UDim.new(0, 22))
	Components.stroke(frame, Theme.Brown, 4)
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1.45
	ratio.Parent = frame
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MaxSize = Vector2.new(900, 640)
	sizeLimit.Parent = frame
	Instance.new("UIScale").Parent = frame

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.fromScale(1, 0.13)
	header.BackgroundColor3 = color
	Components.corner(header, UDim.new(0, 22))
	header.Parent = frame
	Components.text({
		text = title,
		size = UDim2.fromScale(0.8, 0.8),
		position = UDim2.fromScale(0.04, 0.1),
		align = Enum.TextXAlignment.Left,
		strokeColor = Theme.Brown,
		maxTextSize = 42,
		parent = header,
	})
	local close = Components.button("X", Theme.Ketchup, function()
		Windows.close()
	end, header)
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.fromScale(0.985, 0.5)
	close.Size = UDim2.fromScale(0.08, 0.8)
	local closeRatio = Instance.new("UIAspectRatioConstraint")
	closeRatio.Parent = close

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Position = UDim2.fromScale(0, 0.13)
	content.Size = UDim2.fromScale(1, 0.87)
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
	local scale = window.frame:FindFirstChildOfClass("UIScale") :: UIScale
	scale.Scale = 0.6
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
