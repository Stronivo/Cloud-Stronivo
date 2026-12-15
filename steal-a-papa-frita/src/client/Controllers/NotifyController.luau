--!strict
-- Toasts (bottom centre) and the full-screen PAPOI! easter egg.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Components = require(script.Parent.Parent.UI.Components)
local Theme = require(script.Parent.Parent.UI.Theme)
local SoundController = require(script.Parent.SoundController)

local NotifyController = {}

local KIND_COLORS: { [string]: Color3 } = {
	info = Theme.Brown,
	good = Theme.Green,
	bad = Theme.Ketchup,
	money = Theme.Gold,
	rare = Theme.Purple,
}
local KIND_SOUNDS: { [string]: string } = {
	money = "Collect",
	bad = "Error",
	rare = "SecretSpawn",
}

local MAX_TOASTS = 4
local list: Frame
local orderCounter = 0

function NotifyController.toast(text: string, kind: string)
	local color = KIND_COLORS[kind] or Theme.Brown
	local toast = Instance.new("Frame")
	toast.Size = UDim2.fromScale(1, 0.22)
	toast.BackgroundColor3 = color
	toast.BackgroundTransparency = 0.05
	Components.corner(toast, UDim.new(0, 12))
	Components.stroke(toast, Theme.Brown, 2)
	Components.text({
		text = text,
		size = UDim2.fromScale(0.94, 0.8),
		position = UDim2.fromScale(0.03, 0.1),
		color = if kind == "money" then Theme.Brown else Theme.White,
		strokeColor = if kind == "money" then nil else Theme.Brown,
		maxTextSize = 26,
		parent = toast,
	})
	orderCounter += 1
	toast.LayoutOrder = orderCounter -- newest at the bottom
	Components.pop(toast)
	toast.Parent = list
	local count = 0
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			count += 1
		end
	end
	if count > MAX_TOASTS then
		local oldest: Frame? = nil
		for _, child in list:GetChildren() do
			if child:IsA("Frame") and (not oldest or child.LayoutOrder < oldest.LayoutOrder) then
				oldest = child
			end
		end
		if oldest then
			oldest:Destroy()
		end
	end
	if KIND_SOUNDS[kind] then
		SoundController.play(KIND_SOUNDS[kind])
	end
	task.delay(3.5, function()
		if toast.Parent then
			TweenService:Create(toast, Theme.Smooth, { BackgroundTransparency = 1 }):Play()
			task.wait(0.35)
			toast:Destroy()
		end
	end)
end

local function papoi()
	local gui = Components.screen()
	local label = Components.text({
		text = "¡PAPOI!",
		size = UDim2.fromScale(0.8, 0.3),
		position = UDim2.fromScale(0.1, 0.3),
		color = Theme.Gold,
		strokeColor = Theme.Ketchup,
		maxTextSize = 200,
		parent = gui,
	})
	label.ZIndex = 50
	label.Rotation = -8
	SoundController.play("Papoi")
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = label
	TweenService:Create(scale, TweenInfo.new(0.5, Enum.EasingStyle.Elastic), { Scale = 1 }):Play()
	-- confetti
	for _ = 1, 40 do
		local bit = Instance.new("Frame")
		bit.Size = UDim2.fromOffset(10, 16)
		bit.Position = UDim2.fromScale(math.random(), -0.05)
		bit.BackgroundColor3 = (
			{ Theme.Gold, Theme.Ketchup, Theme.Green, Theme.Blue, Theme.Purple }
		)[math.random(1, 5)]
		bit.Rotation = math.random(0, 360)
		bit.ZIndex = 49
		bit.Parent = gui
		TweenService:Create(
			bit,
			TweenInfo.new(math.random(15, 30) / 10, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{
				Position = UDim2.fromScale(bit.Position.X.Scale + (math.random() - 0.5) * 0.3, 1.1),
				Rotation = bit.Rotation + math.random(-360, 360),
			}
		):Play()
		task.delay(3.2, function()
			bit:Destroy()
		end)
	end
	task.delay(2.5, function()
		label:Destroy()
	end)
end

function NotifyController.init(_self: any)
	local gui = Components.screen()
	list = Instance.new("Frame")
	list.Name = "Toasts"
	list.AnchorPoint = Vector2.new(0.5, 1)
	list.Position = UDim2.fromScale(0.5, 0.86)
	list.Size = UDim2.fromScale(0.36, 0.26)
	list.BackgroundTransparency = 1
	list.ZIndex = 40
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Padding = UDim.new(0.02, 0)
	layout.Parent = list
	list.Parent = gui
end

function NotifyController.start(_self: any)
	Remotes.event("Notify").OnClientEvent:Connect(function(text: string, kind: string)
		if kind == "papoi" then
			papoi()
		else
			NotifyController.toast(text, kind)
		end
	end)
end

return NotifyController
