--!strict
-- Base and collection juice, client-only:
--   * coins: every Papa sitting in a base flips a gold coin into the air now and
--     then; on your own Papas the coin carries the income ("+$18").
--   * discovery card: the first time a Papa enters your collection a card pops up
--     with its 3D model, name, rarity and income.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local PapaModels = require(Shared:WaitForChild("PapaModels"))
local Papas = require(Shared:WaitForChild("Config"):WaitForChild("Papas"))
local Rarity = require(Shared:WaitForChild("Rarity"))
local Types = require(Shared:WaitForChild("Types"))

local Components = require(script.Parent.Parent.UI.Components)
local Theme = require(script.Parent.Parent.UI.Theme)
local State = require(script.Parent.Parent.State)
local SoundController = require(script.Parent.SoundController)

local ShowcaseController = {}

local player = Players.LocalPlayer
local COIN_RANGE = 80
local COIN_GOLD = Color3.fromRGB(255, 200, 50)

---------------------------------------------------------------------------
-- Coins over the pedestals

local nextCoin: { [Model]: number } = {}

local function flipCoin(model: Model)
	local root = model.PrimaryPart
	if
		not root
		or root.Transparency >= 1 and not model:FindFirstChildWhichIsA("MeshPart", true)
	then
		return
	end
	local _, size = model:GetBoundingBox()
	local start = model:GetPivot().Position + Vector3.new(0, size.Y * 0.5 + 0.6, 0)
	local coin = Instance.new("Part")
	coin.Name = "CoinFx"
	coin.Shape = Enum.PartType.Cylinder
	coin.Size = Vector3.new(0.25, 1.3, 1.3)
	coin.Color = COIN_GOLD
	coin.Material = Enum.Material.Metal
	coin.Reflectance = 0.2
	coin.Anchored = true
	coin.CanCollide = false
	coin.CanQuery = false
	coin.CanTouch = false
	coin.CastShadow = false
	coin.CFrame = CFrame.new(start) * CFrame.Angles(0, math.random() * 6, 0)
	coin.Parent = workspace
	local info = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(coin, info, {
		CFrame = CFrame.new(start + Vector3.new(0, 3.2, 0)) * CFrame.Angles(0, math.pi * 3, 0),
		Transparency = 1,
	}):Play()
	-- your own Papas show what they earn
	if model:GetAttribute("OwnerId") == player.UserId then
		local stored = root:FindFirstChild("Stored")
		local income = stored and stored:FindFirstChild("Income")
		if income and income:IsA("TextLabel") then
			local gui = Instance.new("BillboardGui")
			gui.Size = UDim2.fromOffset(90, 26)
			gui.StudsOffsetWorldSpace = Vector3.new(0, 1.2, 0)
			gui.LightInfluence = 0
			gui.AlwaysOnTop = false
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Text = string.gsub(income.Text, "/s", "")
			label.TextScaled = true
			label.Font = Theme.TitleFont
			label.TextColor3 = COIN_GOLD
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 2
			stroke.Color = Color3.fromRGB(60, 40, 10)
			stroke.Parent = label
			label.Parent = gui
			gui.Parent = coin
			TweenService:Create(label, info, { TextTransparency = 1 }):Play()
			TweenService:Create(stroke, info, { Transparency = 1 }):Play()
		end
	end
	task.delay(1.2, function()
		coin:Destroy()
	end)
end

local function coinLoop()
	while true do
		task.wait(0.25)
		local map = workspace:FindFirstChild("PapaMap")
		local papas = map and map:FindFirstChild("Papas")
		local camera = workspace.CurrentCamera
		if papas and camera then
			local eye = camera.CFrame.Position
			local now = os.clock()
			for _, model in papas:GetChildren() do
				if model:IsA("Model") and model:GetAttribute("Slot") ~= nil then
					local due = nextCoin[model]
					if not due then
						nextCoin[model] = now + math.random() * 3
					elseif now >= due then
						nextCoin[model] = now + 2.5 + math.random() * 1.5
						if (model:GetPivot().Position - eye).Magnitude < COIN_RANGE then
							flipCoin(model)
						end
					end
				end
			end
			for model in nextCoin do
				if not model.Parent then
					nextCoin[model] = nil
				end
			end
		end
	end
end

---------------------------------------------------------------------------
-- Discovery card

local queue: { string } = {}
local showing = false
local card: Frame
local cardName: TextLabel
local cardRarity: TextLabel
local cardStat: TextLabel
local cardPill: Frame
local cardViewport: ViewportFrame
local cardRays: Frame

local function buildCard()
	local gui = Components.screen()
	card = Instance.new("Frame")
	card.Name = "DiscoveryCard"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.45)
	card.Size = UDim2.fromOffset(300, 360)
	card.BackgroundColor3 = Theme.Surface
	card.Visible = false
	card.ZIndex = 45
	Components.corner(card, UDim.new(0, 22))
	Instance.new("UIScale").Parent = card
	local stroke = Components.stroke(card, Theme.Gold, 3)
	stroke.Name = "Rim"

	-- slowly turning rays behind the model
	cardRays = Instance.new("Frame")
	cardRays.AnchorPoint = Vector2.new(0.5, 0.5)
	cardRays.Position = UDim2.fromScale(0.5, 0.42)
	cardRays.Size = UDim2.fromOffset(240, 240)
	cardRays.BackgroundTransparency = 1
	cardRays.Parent = card
	for i = 0, 5 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.new(0, 34, 1, 0)
		ray.Rotation = i * 30
		ray.BackgroundColor3 = Theme.Gold
		ray.BackgroundTransparency = 0.75
		ray.BorderSizePixel = 0
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Rotation = 90
		fade.Parent = ray
		ray.Parent = cardRays
	end

	Components.text({
		text = "NEW DISCOVERY!",
		size = UDim2.new(1, -20, 0, 34),
		position = UDim2.fromOffset(10, 12),
		color = Theme.Gold,
		strokeColor = Theme.Ink,
		maxTextSize = 30,
		parent = card,
	})
	cardViewport = Instance.new("ViewportFrame")
	cardViewport.AnchorPoint = Vector2.new(0.5, 0)
	cardViewport.Position = UDim2.new(0.5, 0, 0, 50)
	cardViewport.Size = UDim2.fromOffset(200, 190)
	cardViewport.BackgroundTransparency = 1
	cardViewport.Ambient = Color3.fromRGB(210, 210, 210)
	cardViewport.LightColor = Color3.new(1, 1, 1)
	cardViewport.Parent = card
	cardName = Components.text({
		text = "",
		size = UDim2.new(1, -20, 0, 32),
		position = UDim2.fromOffset(10, 246),
		color = Theme.Text,
		maxTextSize = 28,
		parent = card,
	})
	cardPill = Instance.new("Frame")
	cardPill.AnchorPoint = Vector2.new(0.5, 0)
	cardPill.Position = UDim2.new(0.5, 0, 0, 282)
	cardPill.Size = UDim2.fromOffset(130, 26)
	Components.corner(cardPill, UDim.new(1, 0))
	cardPill.Parent = card
	cardRarity = Components.text({
		text = "",
		size = UDim2.fromScale(0.9, 0.8),
		position = UDim2.fromScale(0.05, 0.1),
		color = Theme.White,
		maxTextSize = 18,
		parent = cardPill,
	})
	cardStat = Components.text({
		text = "",
		size = UDim2.new(1, -20, 0, 26),
		position = UDim2.fromOffset(10, 318),
		color = Theme.TextDim,
		font = Theme.BoldFont,
		maxTextSize = 20,
		parent = card,
	})
	card.Parent = gui
end

local function showNext()
	if showing or #queue == 0 then
		return
	end
	local id = table.remove(queue, 1) :: string
	local def = Papas.get(id)
	if not def then
		showNext()
		return
	end
	showing = true
	local info = Rarity.get(def.rarity)
	for _, child in cardViewport:GetChildren() do
		child:Destroy()
	end
	local model = PapaModels.build(def, { effects = false })
	model:PivotTo(CFrame.Angles(0, math.rad(200), 0))
	model.Parent = cardViewport
	local camera = Instance.new("Camera")
	local _, size = model:GetBoundingBox()
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(
		Vector3.new(0, size.Y * 0.05, -(math.max(size.X, size.Y) * 1.25 + 2)),
		Vector3.new(0, 0.3, 0)
	)
	camera.Parent = cardViewport
	cardViewport.CurrentCamera = camera
	cardName.Text = def.name
	cardRarity.Text = string.upper(info.label)
	cardPill.BackgroundColor3 = info.color
	cardStat.Text = "+" .. Format.coins(def.income) .. "/s  ·  added to your Collection"
	local rim = card:FindFirstChild("Rim")
	if rim and rim:IsA("UIStroke") then
		rim.Color = info.color
	end
	for _, ray in cardRays:GetChildren() do
		if ray:IsA("Frame") then
			ray.BackgroundColor3 = info.color
		end
	end
	local scale = card:FindFirstChildOfClass("UIScale") :: UIScale
	scale.Scale = 0.5
	card.Visible = true
	TweenService:Create(
		scale,
		TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
	SoundController.play(if info.order >= 5 then "SecretSpawn" else "Rebirth")
	local spin = TweenService:Create(
		cardRays,
		TweenInfo.new(6, Enum.EasingStyle.Linear),
		{ Rotation = cardRays.Rotation + 120 }
	)
	spin:Play()
	-- turn the model slowly while the card is up
	local t0 = os.clock()
	task.spawn(function()
		while card.Visible and os.clock() - t0 < 3.4 do
			model:PivotTo(CFrame.Angles(0, math.rad(200) + (os.clock() - t0) * 1.2, 0))
			task.wait()
		end
	end)
	task.delay(3.2, function()
		TweenService:Create(
			scale,
			TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Scale = 0 }
		):Play()
		task.wait(0.27)
		card.Visible = false
		spin:Cancel()
		showing = false
		showNext()
	end)
end

function ShowcaseController.init(_self: any)
	buildCard()
end

function ShowcaseController.start(_self: any)
	task.spawn(coinLoop)
	local known: { [string]: boolean }? = nil
	State.observe(function(state: Types.ClientState)
		if not known then
			-- first snapshot: everything already collected is not "new"
			known = table.clone(state.index)
			return
		end
		local seen = known :: { [string]: boolean }
		for id, has in state.index do
			if has and not seen[id] then
				seen[id] = true
				table.insert(queue, id)
			end
		end
		showNext()
	end)
end

return ShowcaseController
