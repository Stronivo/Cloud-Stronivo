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
	info = Theme.Blue,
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
	local color = KIND_COLORS[kind] or Theme.Blue
	-- dark glass pill with a coloured accent bar on the left
	local toast = Instance.new("Frame")
	toast.Size = UDim2.fromScale(1, 0.22)
	Components.glass(toast, UDim.new(0, 12))
	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(0, 6, 0.7, 0)
	bar.Position = UDim2.new(0, 8, 0.15, 0)
	bar.BackgroundColor3 = color
	bar.BorderSizePixel = 0
	Components.corner(bar, UDim.new(1, 0))
	bar.Parent = toast
	Components.text({
		text = text,
		size = UDim2.new(1, -34, 0.72, 0),
		position = UDim2.new(0, 22, 0.14, 0),
		color = Theme.White,
		font = Theme.BoldFont,
		maxTextSize = 22,
		parent = toast,
	})
	orderCounter += 1
	toast.LayoutOrder = -orderCounter -- newest on top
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
			if child:IsA("Frame") and (not oldest or child.LayoutOrder > oldest.LayoutOrder) then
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
			for _, d in toast:GetDescendants() do
				if d:IsA("TextLabel") then
					TweenService:Create(d, Theme.Smooth, { TextTransparency = 1 }):Play()
				end
			end
			task.wait(0.35)
			toast:Destroy()
		end
	end)
end

local function papoi()
	local gui = Components.screen()
	local label = Components.text({
		text = "PAPOI!",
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
	-- top-right column, clear of the windows, the menu and the currency pills
	list.AnchorPoint = Vector2.new(1, 0)
	list.Position = UDim2.new(1, -12, 0, 70)
	list.Size = UDim2.fromOffset(360, 260)
	list.BackgroundTransparency = 1
	list.ZIndex = 40
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.Padding = UDim.new(0, 6)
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
