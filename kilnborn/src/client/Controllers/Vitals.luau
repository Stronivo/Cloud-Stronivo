--!strict
-- Sprint input plus health, stamina and air gauges.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Net = require(script.Parent.Parent.Net)
local Pads = require(script.Parent.Parent.UI.Pads)

local Vitals = {}
local player = Players.LocalPlayer
local EASE = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function gauge(parent: Instance, order: number, width: number, color: Color3)
	local track = Instance.new("Frame")
	track.LayoutOrder = order
	track.Size = UDim2.fromOffset(width, if order == 1 then 14 else 8)
	track.BackgroundColor3 = Color3.fromRGB(38, 32, 36)
	track.BackgroundTransparency = 0.25
	track.BorderSizePixel = 0
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	fill.Parent = track
	track.Parent = parent
	return track,
		function(ratio: number)
			TweenService:Create(fill, EASE, { Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1) }):Play()
		end
end

function Vitals.start()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	end)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Vitals"
	gui.ResetOnSpawn = false
	local column = Instance.new("Frame")
	column.Size = UDim2.fromOffset(280, 50)
	column.BackgroundTransparency = 1
	column.Parent = gui
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 7)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.Parent = column
	local small = Instance.new("UIScale")
	small.Parent = column
	-- on a touch screen the corners belong to the thumbs
	local function settle()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		column.AnchorPoint = Vector2.new(if touch then 0.5 else 0, 1)
		column.Position = if touch then UDim2.new(0.5, 0, 1, -10) else UDim2.new(0, 28, 1, -28)
		list.HorizontalAlignment = if touch
			then Enum.HorizontalAlignment.Center
			else Enum.HorizontalAlignment.Left
		small.Scale = if touch and gui.AbsoluteSize.Y <= 500 then 0.72 else 1
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(settle)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(settle)
	settle()
	local _, setHealth = gauge(column, 1, 280, Color3.fromRGB(206, 84, 58))
	local _, setStamina = gauge(column, 2, 220, Color3.fromRGB(240, 190, 82))
	local airTrack, setAir = gauge(column, 3, 160, Color3.fromRGB(110, 196, 196))
	airTrack.Visible = false
	local mountTrack, setMount = gauge(column, 4, 220, Color3.fromRGB(143, 186, 164))
	mountTrack.Visible = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local function stamina()
		setStamina((player:GetAttribute("Stamina") or 0) / (player:GetAttribute("MaxStamina") or 100))
	end
	player:GetAttributeChangedSignal("Stamina"):Connect(stamina)
	player:GetAttributeChangedSignal("MaxStamina"):Connect(stamina)
	player:GetAttributeChangedSignal("Air"):Connect(function()
		local air = player:GetAttribute("Air") or Config.Vitals.MaxAir
		airTrack.Visible = air < Config.Vitals.MaxAir
		setAir(air / Config.Vitals.MaxAir)
	end)

	player:GetAttributeChangedSignal("MountStamina"):Connect(function()
		local left = player:GetAttribute("MountStamina")
		mountTrack.Visible = left ~= nil
		if left then
			setMount(left / (player:GetAttribute("MountMax") or 100))
		end
	end)

	local function follow(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if humanoid then
			local function health()
				setHealth(humanoid.Health / math.max(1, humanoid.MaxHealth))
			end
			humanoid.HealthChanged:Connect(health)
			health()
		end
	end
	player.CharacterAdded:Connect(follow)
	if player.Character then
		task.spawn(follow, player.Character)
	end

	ContextActionService:BindAction("Sprint", function(_, state)
		if state == Enum.UserInputState.Begin then
			Net.fire("Sprint", true)
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			Net.fire("Sprint", false)
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
	Pads.add("Sprint", "Sprint", function(on)
		Net.fire("Sprint", on)
	end, true)
end

return Vitals
