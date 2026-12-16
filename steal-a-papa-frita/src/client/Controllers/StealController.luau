--!strict
-- Stealing UI: "YOU'RE BEING ROBBED!" alert with a beam to the thief, a guide beam to your
-- own base while carrying, and lock / protection timers for your base.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Components = require(script.Parent.Parent.UI.Components)
local Theme = require(script.Parent.Parent.UI.Theme)
local SoundController = require(script.Parent.SoundController)

local StealController = {}

local player = Players.LocalPlayer

local alertFrame: Frame
local alertText: TextLabel
local statusLabel: TextLabel
local thiefBeam: Beam? = nil
local homeBeam: Beam? = nil
local alertToken = 0

local function rootOf(target: Player): BasePart?
	local character = target.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function attachment(parent: Instance, name: string, position: Vector3?): Attachment
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Attachment") then
		return existing
	end
	local a = Instance.new("Attachment")
	a.Name = name
	if position then
		a.WorldPosition = position
	end
	a.Parent = parent
	return a
end

local function makeBeam(color: Color3): Beam
	local beam = Instance.new("Beam")
	beam.Color = ColorSequence.new(color)
	beam.LightEmission = 1
	beam.Width0 = 0.6
	beam.Width1 = 0.6
	beam.FaceCamera = true
	beam.Segments = 1
	beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	beam.TextureSpeed = 2
	beam.Transparency = NumberSequence.new(0.2)
	return beam
end

local function clearThiefBeam()
	if thiefBeam then
		thiefBeam:Destroy()
		thiefBeam = nil
	end
end

local function onAlert(payload: { [string]: any })
	alertToken += 1
	local token = alertToken
	if payload.state == "stealing" then
		alertText.Text = string.format(
			"YOU'RE BEING ROBBED!\n%s is taking %s",
			tostring(payload.thiefName),
			tostring(payload.papa)
		)
		alertFrame.Visible = true
		Components.pop(alertFrame)
		SoundController.play("StealAlarm")
		clearThiefBeam()
		local thief = Players:GetPlayerByUserId(payload.thief)
		local myRoot = rootOf(player)
		local thiefRoot = thief and rootOf(thief)
		if myRoot and thiefRoot then
			local beam = makeBeam(Theme.Ketchup)
			beam.Attachment0 = attachment(myRoot, "StealBeamA")
			beam.Attachment1 = attachment(thiefRoot, "StealBeamB")
			beam.Parent = myRoot
			thiefBeam = beam
		end
		-- flash
		task.spawn(function()
			while alertToken == token and alertFrame.Visible do
				TweenService
					:Create(alertFrame, TweenInfo.new(0.25), { BackgroundColor3 = Theme.Gold })
					:Play()
				task.wait(0.25)
				TweenService
					:Create(alertFrame, TweenInfo.new(0.25), { BackgroundColor3 = Theme.Ketchup })
					:Play()
				task.wait(0.25)
			end
		end)
		task.delay(30, function()
			if alertToken == token then
				alertFrame.Visible = false
				clearThiefBeam()
			end
		end)
	else
		alertFrame.Visible = false
		clearThiefBeam()
	end
end

local function myPlotModel(): Model?
	local index = player:GetAttribute("PlotIndex")
	local map = workspace:FindFirstChild("PapaMap")
	local plots = map and map:FindFirstChild("Plots")
	local model = plots and type(index) == "number" and plots:FindFirstChild("Plot" .. index)
	return if model and model:IsA("Model") then model else nil
end

local function updateHomeBeam()
	local carrying = player:GetAttribute("Carrying")
	local myRoot = rootOf(player)
	local plot = myPlotModel()
	if carrying and myRoot and plot and plot.PrimaryPart then
		if not homeBeam then
			local beam = makeBeam(Theme.Green)
			beam.Width0 = 1
			beam.Width1 = 1
			homeBeam = beam
		end
		local beam = homeBeam :: Beam
		beam.Attachment0 = attachment(myRoot, "HomeBeamA")
		beam.Attachment1 = attachment(
			plot.PrimaryPart,
			"HomeBeamB",
			plot.PrimaryPart.Position + Vector3.new(0, 3, 0)
		)
		beam.Parent = myRoot
	elseif homeBeam then
		homeBeam:Destroy()
		homeBeam = nil
	end
end

function StealController.init(_self: any)
	local gui = Components.screen()
	alertFrame = Instance.new("Frame")
	alertFrame.Name = "StealAlert"
	alertFrame.AnchorPoint = Vector2.new(0.5, 0)
	alertFrame.Position = UDim2.fromScale(0.5, 0.14)
	alertFrame.Size = UDim2.fromScale(0.34, 0.11)
	alertFrame.BackgroundColor3 = Theme.Ketchup
	alertFrame.Visible = false
	alertFrame.ZIndex = 30
	Components.corner(alertFrame, UDim.new(0, 16))
	Components.sheen(alertFrame, 0.25)
	Components.stroke(alertFrame, Theme.White, 2, 0.3)
	alertText = Components.text({
		text = "",
		size = UDim2.fromScale(0.94, 0.86),
		position = UDim2.fromScale(0.03, 0.07),
		strokeColor = Theme.Brown,
		maxTextSize = 34,
		parent = alertFrame,
	})
	alertFrame.Parent = gui

	statusLabel = Components.text({
		text = "",
		size = UDim2.fromScale(0.3, 0.035),
		position = UDim2.fromScale(0.69, 0.94),
		color = Theme.White,
		strokeColor = Theme.Ink,
		align = Enum.TextXAlignment.Right,
		maxTextSize = 24,
		parent = gui,
	})
end

function StealController.start(_self: any)
	Remotes.event("StealAlert").OnClientEvent:Connect(onAlert)
	player:GetAttributeChangedSignal("Carrying"):Connect(function()
		updateHomeBeam()
		if player:GetAttribute("Carrying") then
			statusLabel.Text = "Take the Papa to your base!"
		end
	end)
	player.CharacterAdded:Connect(function()
		clearThiefBeam()
		if homeBeam then
			homeBeam:Destroy()
			homeBeam = nil
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local plot = myPlotModel()
			local now = workspace:GetServerTimeNow()
			local parts = {}
			if player:GetAttribute("Carrying") then
				table.insert(parts, "Take the Papa to your base!")
			end
			if plot then
				local lockedUntil = plot:GetAttribute("LockedUntil")
				local cooldownUntil = plot:GetAttribute("LockCooldownUntil")
				local protectedUntil = plot:GetAttribute("ProtectedUntil")
				if type(lockedUntil) == "number" and lockedUntil > now then
					table.insert(parts, "Lock: " .. Format.time(lockedUntil - now))
				elseif type(cooldownUntil) == "number" and cooldownUntil > now then
					table.insert(parts, "Lock ready in " .. Format.time(cooldownUntil - now))
				end
				if type(protectedUntil) == "number" and protectedUntil > now then
					table.insert(parts, "Protected: " .. Format.time(protectedUntil - now))
				end
			end
			statusLabel.Text = table.concat(parts, "  •  ")
		end
	end)
end

return StealController
