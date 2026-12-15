--!strict
-- Index window: 25 cards with 3D previews (ViewportFrame), undiscovered papas shown
-- as dark silhouettes, plus a claim button per completed rarity.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local PapaModels = require(Shared:WaitForChild("PapaModels"))
local Papas = require(Shared:WaitForChild("Config"):WaitForChild("Papas"))
local Rarity = require(Shared:WaitForChild("Rarity"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))

local Components = require(script.Parent.Parent.UI.Components)
local Theme = require(script.Parent.Parent.UI.Theme)
local Windows = require(script.Parent.Parent.UI.Windows)
local State = require(script.Parent.Parent.State)

-- Mirrors IndexService.REWARDS (display only; the server decides).
local REWARDS = { 1_000, 10_000, 150_000, 2_000_000, 40_000_000, 300_000_000, 1_000_000_000 }

local IndexController = {}

type Card = {
	frame: Frame,
	viewport: ViewportFrame,
	model: Model,
	name: TextLabel,
	def: Papas.PapaDef,
	discovered: boolean?,
}

local function setSilhouette(model: Model, dark: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local original = d:GetAttribute("OriginalColor")
			if original == nil then
				d:SetAttribute("OriginalColor", d.Color)
				original = d.Color
			end
			d.Color = if dark then Color3.fromRGB(30, 25, 25) else original :: Color3
			if dark then
				d.Material = Enum.Material.SmoothPlastic
			end
		end
	end
end

local function makeCard(parent: Instance, def: Papas.PapaDef, order: number): Card
	local info = Rarity.get(def.rarity)
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Theme.White
	frame.LayoutOrder = order
	Components.corner(frame)
	Components.stroke(frame, info.color, 3)

	local viewport = Instance.new("ViewportFrame")
	viewport.Size = UDim2.fromScale(1, 0.66)
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(200, 200, 200)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.Parent = frame
	local model = PapaModels.build(def, { effects = false })
	model:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(200), 0))
	model.Parent = viewport
	local camera = Instance.new("Camera")
	local _, size = model:GetBoundingBox()
	local distance = math.max(size.X, size.Y) * 1.25 + 2
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(Vector3.new(0, size.Y * 0.05, -distance), Vector3.new(0, 0.3, 0))
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local name = Components.text({
		text = "???",
		size = UDim2.fromScale(0.94, 0.18),
		position = UDim2.fromScale(0.03, 0.66),
		color = Theme.Brown,
		maxTextSize = 18,
		parent = frame,
	})
	Components.text({
		text = info.label,
		size = UDim2.fromScale(0.94, 0.14),
		position = UDim2.fromScale(0.03, 0.84),
		color = info.color,
		strokeColor = Theme.Brown,
		maxTextSize = 16,
		parent = frame,
	})
	frame.Parent = parent
	return {
		frame = frame,
		viewport = viewport,
		model = model,
		name = name,
		def = def,
		discovered = nil,
	}
end

function IndexController.init(_self: any)
	local window = Windows.create("Index", "COLECCIÓN", Theme.Blue)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.fromScale(1, 0.78)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 8
	scroll.ScrollBarImageColor3 = Theme.Brown
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.185, 0, 0, 150)
	grid.CellPadding = UDim2.new(0.012, 0, 0, 10)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll
	scroll.Parent = window.content

	local cards: { Card } = {}
	local sorted = table.clone(Papas.LIST)
	table.sort(sorted, function(a: Papas.PapaDef, b: Papas.PapaDef)
		local ra, rb = Rarity.get(a.rarity).order, Rarity.get(b.rarity).order
		if ra ~= rb then
			return ra < rb
		end
		return a.price < b.price
	end)
	for i, def in sorted do
		table.insert(cards, makeCard(scroll, def, i))
	end

	-- Rarity reward buttons
	local rewardsBar = Instance.new("Frame")
	rewardsBar.Size = UDim2.fromScale(1, 0.18)
	rewardsBar.Position = UDim2.fromScale(0, 0.81)
	rewardsBar.BackgroundTransparency = 1
	local barLayout = Instance.new("UIListLayout")
	barLayout.FillDirection = Enum.FillDirection.Horizontal
	barLayout.Padding = UDim.new(0.01, 0)
	barLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	barLayout.Parent = rewardsBar
	rewardsBar.Parent = window.content
	local rewardButtons: { [string]: TextButton } = {}
	for _, info in Rarity.LIST do
		local button = Components.button(info.label, info.color, function()
			Remotes.event("ClaimIndexReward"):FireServer(info.id)
		end, rewardsBar)
		button.Size = UDim2.fromScale(0.135, 1)
		rewardButtons[info.id] = button
	end

	State.observe(function(state: Types.ClientState)
		for _, card in cards do
			local discovered = state.index[card.def.id] == true
			if card.discovered ~= discovered then
				card.discovered = discovered
				setSilhouette(card.model, not discovered)
				card.name.Text = if discovered then card.def.name else "???"
			end
		end
		for _, info in Rarity.LIST do
			local total, have = 0, 0
			for _, def in Papas.LIST do
				if def.rarity == info.id then
					total += 1
					if state.index[def.id] then
						have += 1
					end
				end
			end
			local button = rewardButtons[info.id]
			local reward = REWARDS[info.order] or 0
			button.Text =
				string.format("%s %d/%d\n%s", info.label, have, total, Format.coins(reward))
			local claimed = state.indexRewards[info.id] == true
			if claimed then
				button.Text = info.label .. "\n¡RECLAMADO!"
			end
			Components.setDisabled(button, have < total or claimed, info.color)
		end
	end)
end

return IndexController
