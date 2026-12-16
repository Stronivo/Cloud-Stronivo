--!strict
-- Collection window: a catalogue of all 25 Papas. Filter chips (all, owned, each
-- rarity), a discovery progress bar, cards with a 3D preview (ViewportFrame) on a
-- rarity-tinted background, rarity pill and income; undiscovered Papas are dark
-- silhouettes. Rarity completion rewards are claimed from the bottom bar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local PapaModels = require(Shared:WaitForChild("PapaModels"))
local Papas = require(Shared:WaitForChild("Config"):WaitForChild("Papas"))
local Rarity = require(Shared:WaitForChild("Rarity"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))

local Components = require(script.Parent.Parent.UI.Components)
local Sections = require(script.Parent.Parent.UI.Sections)
local Theme = require(script.Parent.Parent.UI.Theme)
local Windows = require(script.Parent.Parent.UI.Windows)
local State = require(script.Parent.Parent.State)

-- Mirrors IndexService.REWARDS (display only; the server decides).
local REWARDS = { 1_000, 10_000, 150_000, 2_000_000, 40_000_000, 300_000_000, 1_000_000_000 }

local IndexController = {}

type Card = {
	frame: Frame,
	model: Model,
	name: TextLabel,
	stat: TextLabel,
	def: Papas.PapaDef,
	discovered: boolean?,
}

local function setSilhouette(model: Model, dark: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local original = d:GetAttribute("OriginalColor")
			if original == nil then
				d:SetAttribute("OriginalColor", d.Color)
				d:SetAttribute("OriginalMaterial", d.Material.Name)
				original = d.Color
			end
			d.Color = if dark then Color3.fromRGB(35, 32, 45) else original :: Color3
			if dark then
				d.Material = Enum.Material.SmoothPlastic
			else
				local material = d:GetAttribute("OriginalMaterial")
				if type(material) == "string" then
					d.Material = (Enum.Material :: any)[material]
				end
			end
		end
	end
end

local function makeCard(parent: Instance, def: Papas.PapaDef, order: number): Card
	local info = Rarity.get(def.rarity)
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Theme.Card
	frame.LayoutOrder = order
	Components.corner(frame)
	Components.stroke(frame, Theme.tint(info.color, 0.35), 2)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(Theme.tint(info.color, 0.55), Color3.new(1, 1, 1))
	gradient.Rotation = 90
	gradient.Parent = frame

	local viewport = Instance.new("ViewportFrame")
	viewport.Size = UDim2.fromScale(1, 0.62)
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(210, 210, 210)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.Parent = frame
	local model = PapaModels.build(def, { effects = false })
	model:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(200), 0))
	model.Parent = viewport
	local camera = Instance.new("Camera")
	local _, size = model:GetBoundingBox()
	local distance = math.max(size.X, size.Y) * 1.2 + 2
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(Vector3.new(0, size.Y * 0.05, -distance), Vector3.new(0, 0.3, 0))
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local name = Components.text({
		text = "???",
		size = UDim2.fromScale(0.92, 0.14),
		position = UDim2.fromScale(0.04, 0.62),
		color = Theme.Text,
		maxTextSize = 17,
		parent = frame,
	})
	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromScale(0.7, 0.1)
	pill.Position = UDim2.fromScale(0.15, 0.77)
	pill.BackgroundColor3 = info.color
	Components.corner(pill, UDim.new(1, 0))
	pill.Parent = frame
	Components.text({
		text = string.upper(info.label),
		size = UDim2.fromScale(0.9, 0.8),
		position = UDim2.fromScale(0.05, 0.1),
		color = Theme.White,
		strokeColor = Theme.shade(info.color, 0.5),
		maxTextSize = 13,
		parent = pill,
	})
	local stat = Components.text({
		text = "",
		size = UDim2.fromScale(0.9, 0.1),
		position = UDim2.fromScale(0.05, 0.88),
		color = Theme.TextDim,
		font = Theme.BoldFont,
		maxTextSize = 14,
		parent = frame,
	})
	frame.Parent = parent
	return { frame = frame, model = model, name = name, stat = stat, def = def, discovered = nil }
end

function IndexController.init(_self: any)
	local section = Sections.get("Index")
	local window = Windows.create("Index", section.title, section.color, section.icon)

	-- Filter chips
	local filters = Instance.new("Frame")
	filters.Size = UDim2.fromScale(1, 0.07)
	filters.BackgroundTransparency = 1
	local filterLayout = Instance.new("UIListLayout")
	filterLayout.FillDirection = Enum.FillDirection.Horizontal
	filterLayout.Padding = UDim.new(0, 6)
	filterLayout.SortOrder = Enum.SortOrder.LayoutOrder
	filterLayout.Parent = filters
	filters.Parent = window.content

	-- Discovery progress
	local progressText = Components.text({
		text = "",
		size = UDim2.fromScale(0.3, 0.05),
		position = UDim2.fromScale(0, 0.085),
		color = Theme.TextDim,
		font = Theme.BoldFont,
		align = Enum.TextXAlignment.Left,
		maxTextSize = 16,
		parent = window.content,
	})
	local progressBar, setProgress = Components.progressBar(window.content, section.color)
	progressBar.Size = UDim2.fromScale(0.68, 0.025)
	progressBar.Position = UDim2.fromScale(0.31, 0.1)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.fromScale(1, 0.66)
	scroll.Position = UDim2.fromScale(0, 0.15)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = Theme.Grey
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.18, 0, 0, 168)
	grid.CellPadding = UDim2.new(0.0175, 0, 0, 10)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll
	local scrollPad = Instance.new("UIPadding")
	scrollPad.PaddingTop = UDim.new(0, 4)
	scrollPad.PaddingLeft = UDim.new(0, 2)
	scrollPad.Parent = scroll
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

	-- Filtering
	local activeFilter = "All"
	local setters: { [string]: (boolean) -> () } = {}
	local function applyFilter()
		for _, card in cards do
			card.frame.Visible = activeFilter == "All"
				or (activeFilter == "Owned" and card.discovered == true)
				or card.def.rarity == activeFilter
		end
		for id, set in setters do
			set(id == activeFilter)
		end
	end
	local filterDefs: { { id: string, label: string, color: Color3 } } = {
		{ id = "All", label = "ALL", color = section.color },
		{ id = "Owned", label = "OWNED", color = Theme.Green },
	}
	for _, info in Rarity.LIST do
		table.insert(
			filterDefs,
			{ id = info.id, label = string.upper(info.label), color = info.color }
		)
	end
	for i, f in filterDefs do
		local chip, set = Components.chip(filters, f.label, f.color, function()
			activeFilter = f.id
			applyFilter()
		end)
		chip.LayoutOrder = i
		chip.Size = UDim2.new(0, if #f.label > 7 then 92 elseif #f.label > 4 then 72 else 54, 1, 0)
		setters[f.id] = set
	end
	applyFilter()

	-- Rarity reward bar
	local rewardsBar = Instance.new("Frame")
	rewardsBar.Size = UDim2.fromScale(1, 0.16)
	rewardsBar.Position = UDim2.fromScale(0, 0.84)
	rewardsBar.BackgroundTransparency = 1
	local barLayout = Instance.new("UIListLayout")
	barLayout.FillDirection = Enum.FillDirection.Horizontal
	barLayout.Padding = UDim.new(0.008, 0)
	barLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	barLayout.Parent = rewardsBar
	rewardsBar.Parent = window.content
	local rewardButtons: { [string]: TextButton } = {}
	for _, info in Rarity.LIST do
		local button = Components.button(info.label, info.color, function()
			Remotes.event("ClaimIndexReward"):FireServer(info.id)
		end, rewardsBar)
		button.Size = UDim2.fromScale(0.136, 1)
		local constraint = button:FindFirstChildOfClass("UITextSizeConstraint")
		if constraint then
			constraint.MaxTextSize = 15
		end
		rewardButtons[info.id] = button
	end

	State.observe(function(state: Types.ClientState)
		local found = 0
		for _, card in cards do
			local discovered = state.index[card.def.id] == true
			if discovered then
				found += 1
			end
			if card.discovered ~= discovered then
				card.discovered = discovered
				setSilhouette(card.model, not discovered)
				card.name.Text = if discovered then card.def.name else "???"
				card.stat.Text = if discovered
					then "+" .. Format.coins(card.def.income) .. "/s"
					else "Not found yet"
			end
		end
		progressText.Text = string.format("DISCOVERED %d / %d", found, #cards)
		setProgress(found / #cards)
		applyFilter()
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
			local claimed = state.indexRewards[info.id] == true
			button.Text = if claimed
				then info.label .. "\nCLAIMED ✓"
				else string.format(
					"%s %d/%d\n%s",
					info.label,
					have,
					total,
					Format.coins(reward)
				)
			Components.setDisabled(button, have < total or claimed, info.color)
		end
	end)
end

return IndexController
