--!strict
-- Client-side juice: spinning speed tokens, pickup bursts with floating text,
-- "NEW PAPA!" / "CAUGHT!" pops, grow-up sparkles and the red chase warning.
-- Purely visual; the server decides everything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Components = require(script.Parent.Parent.UI.Components)
local SoundController = require(script.Parent.SoundController)

local EffectsController = {}

local player = Players.LocalPlayer
local HEAVY = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local chaseFrame: Frame
local chaseLabel: TextLabel
local popLabel: TextLabel

---------------------------------------------------------------------------
-- World effects

local function anchorPart(position: Vector3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Position = position
	p.Parent = workspace
	return p
end

local function burst(position: Vector3, color: Color3, count: number, ring: boolean)
	local holder = anchorPart(position)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SPARKLE
	emitter.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Speed = NumberRange.new(10, 22)
	emitter.Lifetime = NumberRange.new(0.5, 0.9)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 4
	emitter.Rate = 0
	emitter.Parent = holder
	emitter:Emit(count)
	if ring then
		local shock = Instance.new("Part")
		shock.Anchored = true
		shock.CanCollide = false
		shock.CanQuery = false
		shock.CanTouch = false
		shock.Shape = Enum.PartType.Cylinder
		shock.Material = Enum.Material.Neon
		shock.Color = color
		shock.Size = Vector3.new(0.2, 2, 2)
		shock.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2)
		shock.Transparency = 0.2
		shock.Parent = workspace
		TweenService:Create(shock, TweenInfo.new(0.45, Enum.EasingStyle.Quad), {
			Size = Vector3.new(0.2, 14, 14),
			Transparency = 1,
		}):Play()
		task.delay(0.5, function()
			shock:Destroy()
		end)
	end
	task.delay(1.5, function()
		holder:Destroy()
	end)
end

local function floatText(position: Vector3, text: string, color: Color3)
	local holder = anchorPart(position)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 50)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2, 0)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.FontFace = HEAVY
	label.TextColor3 = color
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(20, 20, 40)
	stroke.Parent = label
	label.Parent = gui
	gui.Parent = holder
	local info = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, info, { StudsOffsetWorldSpace = Vector3.new(0, 8, 0) }):Play()
	TweenService:Create(label, info, { TextTransparency = 1 }):Play()
	TweenService:Create(stroke, info, { Transparency = 1 }):Play()
	task.delay(1.2, function()
		holder:Destroy()
	end)
end

local function myPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Big centred word that pops in and fades. The outline (UIStroke) fades with the
-- text and the label is hidden afterwards; a newer pop cancels an older fade.
local popToken = 0

local function pop(text: string, color: Color3)
	popToken += 1
	local token = popToken
	local stroke = popLabel:FindFirstChildOfClass("UIStroke")
	popLabel.Text = text
	popLabel.TextColor3 = color
	popLabel.TextTransparency = 0
	if stroke then
		stroke.Transparency = 0
	end
	popLabel.Visible = true
	local scale = popLabel:FindFirstChildOfClass("UIScale") :: UIScale
	scale.Scale = 0.3
	TweenService:Create(
		scale,
		TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
	task.delay(1.1, function()
		if token ~= popToken then
			return
		end
		local fade = TweenInfo.new(0.4)
		TweenService:Create(popLabel, fade, { TextTransparency = 1 }):Play()
		if stroke then
			TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
		end
		task.delay(0.45, function()
			if token == popToken then
				popLabel.Visible = false
			end
		end)
	end)
end

local function onEffect(payload: { [string]: any })
	local kind = payload.kind
	if kind == "token" then
		local position = if typeof(payload.position) == "Vector3"
			then payload.position
			else myPosition()
		if position then
			burst(position, Color3.fromRGB(80, 180, 255), 28, true)
			floatText(position, tostring(payload.text or "+SPEED"), Color3.fromRGB(120, 210, 255))
		end
		SoundController.play("Orb")
	elseif kind == "caught" then
		local position = myPosition()
		if position then
			burst(position + Vector3.new(0, 4, 0), Color3.fromRGB(255, 210, 60), 60, true)
		end
		pop(tostring(payload.text or "NEW PAPA!"), Color3.fromRGB(255, 220, 80))
		SoundController.play("Buy")
	elseif kind == "busted" then
		local position = myPosition()
		if position then
			burst(position + Vector3.new(0, 3, 0), Color3.fromRGB(255, 60, 50), 40, true)
		end
		pop(tostring(payload.text or "CAUGHT!"), Color3.fromRGB(255, 80, 70))
		SoundController.play("Error")
	end
end

local function onGrew(payload: { [string]: any })
	local position = if typeof(payload.position) == "Vector3" then payload.position else nil
	if position then
		burst(position, Color3.fromRGB(255, 215, 70), 50, true)
		floatText(
			position + Vector3.new(0, 3, 0),
			tostring(payload.stage) .. "!",
			Color3.fromRGB(255, 225, 90)
		)
	end
	SoundController.play("Collect")
end

---------------------------------------------------------------------------
-- Chase warning

local function updateChase()
	local name = player:GetAttribute("ChasedBy")
	if type(name) == "string" then
		chaseLabel.Text = "RUN!  " .. string.upper(name) .. " IS CHASING YOU!"
		chaseFrame.Visible = true
	else
		chaseFrame.Visible = false
	end
end

---------------------------------------------------------------------------

function EffectsController.init(_self: any)
	local gui = Components.screen()
	-- red edge vignette made of four gradient strips
	chaseFrame = Instance.new("Frame")
	chaseFrame.Name = "ChaseWarning"
	chaseFrame.Size = UDim2.fromScale(1, 1)
	chaseFrame.BackgroundTransparency = 1
	chaseFrame.Visible = false
	chaseFrame.ZIndex = 40
	chaseFrame.Parent = gui
	local edges = {
		{ UDim2.fromScale(1, 0.18), UDim2.fromScale(0, 0), 90 },
		{ UDim2.fromScale(1, 0.18), UDim2.fromScale(0, 0.82), -90 },
		{ UDim2.fromScale(0.12, 1), UDim2.fromScale(0, 0), 0 },
		{ UDim2.fromScale(0.12, 1), UDim2.fromScale(0.88, 0), 180 },
	}
	for _, e in edges do
		local strip = Instance.new("Frame")
		strip.Size = e[1] :: UDim2
		strip.Position = e[2] :: UDim2
		strip.BackgroundColor3 = Color3.fromRGB(255, 30, 30)
		strip.BorderSizePixel = 0
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = e[3] :: number
		gradient.Transparency = NumberSequence.new(0.35, 1)
		gradient.Parent = strip
		strip.Parent = chaseFrame
	end
	chaseLabel = Instance.new("TextLabel")
	chaseLabel.AnchorPoint = Vector2.new(0.5, 0)
	chaseLabel.Position = UDim2.fromScale(0.5, 0.17)
	chaseLabel.Size = UDim2.fromScale(0.6, 0.07)
	chaseLabel.BackgroundTransparency = 1
	chaseLabel.FontFace = HEAVY
	chaseLabel.TextScaled = true
	chaseLabel.TextColor3 = Color3.fromRGB(255, 235, 235)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(150, 0, 0)
	stroke.Parent = chaseLabel
	chaseLabel.Parent = chaseFrame

	popLabel = Instance.new("TextLabel")
	popLabel.Name = "Pop"
	popLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	popLabel.Position = UDim2.fromScale(0.5, 0.38)
	popLabel.Size = UDim2.fromScale(0.5, 0.13)
	popLabel.BackgroundTransparency = 1
	popLabel.FontFace = HEAVY
	popLabel.TextScaled = true
	popLabel.Visible = false
	popLabel.ZIndex = 45
	local popStroke = Instance.new("UIStroke")
	popStroke.Thickness = 4
	popStroke.Color = Color3.fromRGB(30, 20, 40)
	popStroke.Parent = popLabel
	Instance.new("UIScale").Parent = popLabel
	popLabel.Parent = gui
end

function EffectsController.start(_self: any)
	Remotes.event("Effect").OnClientEvent:Connect(onEffect)
	Remotes.event("PapaGrew").OnClientEvent:Connect(onGrew)
	player:GetAttributeChangedSignal("ChasedBy"):Connect(updateChase)
	updateChase()

	-- Spin and bob the speed tokens; pulse the chase warning.
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		if chaseFrame.Visible then
			for _, strip in chaseFrame:GetChildren() do
				if strip:IsA("Frame") then
					strip.BackgroundTransparency = 0.25 + math.abs(math.sin(t * 5)) * 0.4
				end
			end
		end
		local map = workspace:FindFirstChild("PapaMap")
		local tokens = map and map:FindFirstChild("SpeedOrbs")
		if not tokens then
			return
		end
		for _, token in tokens:GetChildren() do
			if token:IsA("BasePart") then
				local baseY = token:GetAttribute("Bob")
				if type(baseY) == "number" then
					local p = token.Position
					token.CFrame = CFrame.new(p.X, baseY + math.sin(t * 2 + p.X) * 0.5, p.Z)
						* CFrame.Angles(0, t * 2.5 + p.Z, 0)
				end
			end
		end
	end)
end

return EffectsController
