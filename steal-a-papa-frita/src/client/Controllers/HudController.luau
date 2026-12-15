--!strict
-- Top bar (coins, speed, $/s, event timer) and the left menu buttons.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local Components = require(script.Parent.Parent.UI.Components)
local Theme = require(script.Parent.Parent.UI.Theme)
local Windows = require(script.Parent.Parent.UI.Windows)
local State = require(script.Parent.Parent.State)

local HudController = {
	eventLabel = (nil :: any) :: TextLabel,
}

type Counter = { label: TextLabel, value: NumberValue, format: (number) -> string, frame: Frame }

local function counter(
	parent: Instance,
	icon: string,
	color: Color3,
	order: number,
	format: (number) -> string
): Counter
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(0.3, 1)
	frame.BackgroundColor3 = Theme.Cream
	frame.LayoutOrder = order
	Components.corner(frame, UDim.new(1, 0))
	Components.stroke(frame, Theme.Brown, 3)
	local badge = Instance.new("Frame")
	badge.Size = UDim2.fromScale(1, 1)
	badge.SizeConstraint = Enum.SizeConstraint.RelativeYY
	badge.BackgroundColor3 = color
	Components.corner(badge, UDim.new(1, 0))
	Components.stroke(badge, Theme.Brown, 3)
	badge.Parent = frame
	Components.text({
		text = icon,
		size = UDim2.fromScale(0.8, 0.8),
		position = UDim2.fromScale(0.1, 0.1),
		strokeColor = Theme.Brown,
		parent = badge,
	})
	local label = Components.text({
		text = "0",
		size = UDim2.fromScale(0.68, 0.8),
		position = UDim2.fromScale(0.3, 0.1),
		color = Theme.Brown,
		align = Enum.TextXAlignment.Left,
		maxTextSize = 34,
		parent = frame,
	})
	frame.Parent = parent
	local value = Instance.new("NumberValue")
	value.Changed:Connect(function(v)
		label.Text = format(v)
	end)
	return { label = label, value = value, format = format, frame = frame }
end

local function animateTo(c: Counter, target: number)
	if math.abs(target - c.value.Value) < 1 then
		c.value.Value = target
		return
	end
	local grew = target > c.value.Value
	TweenService:Create(c.value, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Value = target })
		:Play()
	if grew then
		Components.pop(c.frame)
	end
end

local MENU: { { any } } = {
	{ "Shop", "TIENDA", Theme.Orange },
	{ "Index", "COLECCIÓN", Theme.Blue },
	{ "Upgrades", "MEJORAS", Theme.Green },
	{ "Worlds", "MUNDOS", Theme.Purple },
	{ "Rebirth", "RENACER", Theme.Ketchup },
	{ "Daily", "PREMIOS", Theme.Gold },
}

function HudController.init(_self: any)
	local gui = Components.screen()

	-- Top bar
	local top = Instance.new("Frame")
	top.Name = "TopBar"
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.fromScale(0.5, 0.015)
	top.Size = UDim2.fromScale(0.62, 0.065)
	top.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0.02, 0)
	layout.Parent = top
	top.Parent = gui

	local coins = counter(top, "$", Theme.Gold, 1, Format.short)
	local speed = counter(top, "»", Theme.Blue, 2, Format.short)
	local income = counter(top, "+", Theme.Green, 3, function(v)
		return Format.coins(v) .. "/s"
	end)

	-- Event timer under the bar
	local eventLabel = Components.text({
		text = "",
		size = UDim2.fromScale(0.4, 0.035),
		position = UDim2.fromScale(0.3, 0.088),
		color = Theme.Gold,
		strokeColor = Theme.Brown,
		maxTextSize = 26,
		parent = gui,
	})
	eventLabel.Name = "EventTimer"
	HudController.eventLabel = eventLabel

	State.observe(function(state)
		animateTo(coins, state.coins)
		animateTo(speed, state.speed)
		animateTo(income, state.incomePerSecond)
	end)

	-- Left menu
	local menu = Instance.new("Frame")
	menu.Name = "Menu"
	-- Kept below the Roblox chat window (top-left), which otherwise covers the
	-- first button and swallows its clicks.
	menu.AnchorPoint = Vector2.new(0, 0.5)
	menu.Position = UDim2.fromScale(0.01, 0.64)
	menu.Size = UDim2.fromScale(0.09, 0.56)
	menu.BackgroundTransparency = 1
	local menuLayout = Instance.new("UIListLayout")
	menuLayout.Padding = UDim.new(0.02, 0)
	menuLayout.SortOrder = Enum.SortOrder.LayoutOrder
	menuLayout.Parent = menu
	local constraint = Instance.new("UISizeConstraint")
	constraint.MinSize = Vector2.new(70, 0)
	constraint.Parent = menu
	menu.Parent = gui
	for i, item in MENU do
		local button = Components.button(item[2] :: string, item[3] :: Color3, function()
			Windows.toggle(item[1] :: string)
		end, menu)
		button.Size = UDim2.fromScale(1, 0.15)
		button.LayoutOrder = i
	end
end

return HudController
