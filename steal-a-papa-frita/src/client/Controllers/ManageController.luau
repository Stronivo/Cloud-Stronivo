--!strict
-- Manage window for a Papa in your own base (opened by its "Manage" prompt):
-- 3D preview, name, rarity, growth stage, income, stored cash; SELL and RELEASE
-- (both ask for confirmation) and a slot grid to move / swap it. The client only
-- sends the request (ManagePapa); the server validates and applies it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Format"))
local Growth = require(Shared:WaitForChild("Config"):WaitForChild("Growth"))
local PapaModels = require(Shared:WaitForChild("PapaModels"))
local Papas = require(Shared:WaitForChild("Config"):WaitForChild("Papas"))
local Rarity = require(Shared:WaitForChild("Rarity"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Components = require(script.Parent.Parent.UI.Components)
local Confirm = require(script.Parent.Parent.UI.Confirm)
local Theme = require(script.Parent.Parent.UI.Theme)
local Windows = require(script.Parent.Parent.UI.Windows)
local State = require(script.Parent.Parent.State)

local ManageController = {}

local player = Players.LocalPlayer
local MAX_SLOTS = 20

local window: Windows.Window
local viewport: ViewportFrame
local nameLabel: TextLabel
local rarityPill: Frame
local rarityLabel: TextLabel
local statsLabel: TextLabel
local sellButton: TextButton
local releaseButton: TextButton
local slotButtons: { TextButton } = {}
local current: Model? = nil
local watcher: RBXScriptConnection? = nil
-- what the buttons act on (set by open)
local currentSlot = 0
local currentValue = 0
local currentStored = "$0"
local currentName = ""

-- Your Papas in your base, by slot (read from the models the server placed).
local function myPapasBySlot(): { [number]: Model }
	local result: { [number]: Model } = {}
	local map = workspace:FindFirstChild("PapaMap")
	local papas = map and map:FindFirstChild("Papas")
	if papas then
		for _, model in papas:GetChildren() do
			local slot = model:GetAttribute("Slot")
			if
				model:IsA("Model")
				and model:GetAttribute("OwnerId") == player.UserId
				and type(slot) == "number"
			then
				result[slot] = model
			end
		end
	end
	return result
end

local function storedOf(model: Model): string
	local root = model.PrimaryPart
	local gui = root and root:FindFirstChild("Stored")
	local amount = gui and gui:FindFirstChild("Amount")
	return if amount and amount:IsA("TextLabel") then amount.Text else "$0"
end

local function refreshSlots(model: Model)
	local slotCount = if State.current then State.current.slotCount else 10
	local mine = myPapasBySlot()
	local here = model:GetAttribute("Slot")
	for i, button in slotButtons do
		local other = mine[i]
		local otherDef = other and Papas.get(other:GetAttribute("PapaId") :: string)
		if i > slotCount then
			button.Text = i .. "\n🔒"
			Components.setDisabled(button, true, Theme.Blue)
		elseif i == here then
			button.Text = i .. "\nHERE"
			Components.setDisabled(button, true, Theme.Gold)
			button.BackgroundColor3 = Theme.Gold
		else
			button.Text = if otherDef then i .. "\n" .. otherDef.name else i .. "\nEmpty"
			Components.setDisabled(button, false, if otherDef then Theme.Purple else Theme.Blue)
		end
	end
end

local function close()
	current = nil
	if watcher then
		watcher:Disconnect()
		watcher = nil
	end
	if Windows.isOpen("Manage") then
		Windows.close()
	end
end

function ManageController.open(model: Model)
	local id = model:GetAttribute("PapaId")
	local def = if type(id) == "string" then Papas.get(id) else nil
	if not def or model:GetAttribute("OwnerId") ~= player.UserId then
		return
	end
	current = model
	local info = Rarity.get(def.rarity)
	local golden = model:GetAttribute("Golden") == true
	local rawStage = model:GetAttribute("Stage")
	local stageIndex = if type(rawStage) == "number" then rawStage else 1
	local stage = Growth.STAGES[stageIndex] or Growth.STAGES[1]
	local value = Economy.sellValue(def.price, def.income, stageIndex, golden)
	local income = def.income * (if golden then Papas.GOLDEN_MULTIPLIER else 1) * stage.income

	-- preview
	for _, child in viewport:GetChildren() do
		child:Destroy()
	end
	local preview = PapaModels.build(def, { golden = golden, effects = false })
	preview:PivotTo(CFrame.Angles(0, math.rad(200), 0))
	preview.Parent = viewport
	local camera = Instance.new("Camera")
	local _, size = preview:GetBoundingBox()
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(
		Vector3.new(0, size.Y * 0.05, -(math.max(size.X, size.Y) * 1.25 + 2)),
		Vector3.new(0, 0.3, 0)
	)
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	nameLabel.Text = (if golden then "Golden " else "") .. def.name
	rarityPill.BackgroundColor3 = info.color
	rarityLabel.Text = string.upper(info.label)
	local stored = storedOf(model)
	statsLabel.Text =
		string.format("%s  ·  +%s/s\nStored cash: %s", stage.label, Format.coins(income), stored)
	sellButton.Text = "SELL " .. Format.coins(value)
	local slot = model:GetAttribute("Slot") :: number
	refreshSlots(model)
	Windows.open("Manage")

	if watcher then
		watcher:Disconnect()
	end
	-- the Papa left the pedestal (stolen, sold, moved): this window is stale
	watcher = model.AncestryChanged:Connect(function(_, parent)
		if not parent and current == model then
			close()
		end
	end)

	currentSlot = slot
	currentValue = value
	currentStored = stored
	currentName = def.name
end

function ManageController.init(_self: any)
	window = Windows.create("Manage", "MANAGE PAPA", Theme.Gold, "🥔")
	local content = window.content

	viewport = Instance.new("ViewportFrame")
	viewport.Size = UDim2.fromScale(0.3, 0.5)
	viewport.BackgroundColor3 = Theme.Card
	viewport.Ambient = Color3.fromRGB(210, 210, 210)
	viewport.LightColor = Color3.new(1, 1, 1)
	Components.corner(viewport)
	viewport.Parent = content

	nameLabel = Components.text({
		text = "",
		size = UDim2.fromScale(0.66, 0.11),
		position = UDim2.fromScale(0.33, 0.01),
		color = Theme.Text,
		align = Enum.TextXAlignment.Left,
		maxTextSize = 30,
		parent = content,
	})
	rarityPill = Instance.new("Frame")
	rarityPill.Size = UDim2.fromScale(0.18, 0.06)
	rarityPill.Position = UDim2.fromScale(0.33, 0.13)
	Components.corner(rarityPill, UDim.new(1, 0))
	rarityPill.Parent = content
	rarityLabel = Components.text({
		text = "",
		size = UDim2.fromScale(0.9, 0.8),
		position = UDim2.fromScale(0.05, 0.1),
		color = Theme.White,
		maxTextSize = 16,
		parent = rarityPill,
	})
	statsLabel = Components.text({
		text = "",
		size = UDim2.fromScale(0.66, 0.14),
		position = UDim2.fromScale(0.33, 0.21),
		color = Theme.TextDim,
		font = Theme.BoldFont,
		align = Enum.TextXAlignment.Left,
		maxTextSize = 20,
		parent = content,
	})

	sellButton = Components.button("SELL", Theme.Green, function()
		local slot = currentSlot
		Confirm.ask(
			"Sell " .. currentName .. "?",
			string.format(
				"You get %s (+%s stored cash). It stays in your Collection.",
				Format.coins(currentValue),
				currentStored
			),
			"SELL",
			Theme.Green,
			function()
				Remotes.event("ManagePapa"):FireServer("sell", slot)
				close()
			end
		)
	end, content)
	sellButton.Name = "SellButton"
	sellButton.Position = UDim2.fromScale(0.33, 0.38)
	sellButton.Size = UDim2.fromScale(0.32, 0.12)

	releaseButton = Components.button("RELEASE", Theme.Ketchup, function()
		local slot = currentSlot
		Confirm.ask(
			"Release " .. currentName .. "?",
			"It goes back to the wild for free (stored cash is collected). It stays in your Collection.",
			"RELEASE",
			Theme.Ketchup,
			function()
				Remotes.event("ManagePapa"):FireServer("release", slot)
				close()
			end
		)
	end, content)
	releaseButton.Name = "ReleaseButton"
	releaseButton.Position = UDim2.fromScale(0.67, 0.38)
	releaseButton.Size = UDim2.fromScale(0.32, 0.12)

	Components.text({
		text = "MOVE TO SLOT (tap a slot to move or swap)",
		size = UDim2.fromScale(1, 0.06),
		position = UDim2.fromScale(0, 0.53),
		color = Theme.TextDim,
		font = Theme.BoldFont,
		align = Enum.TextXAlignment.Left,
		maxTextSize = 16,
		parent = content,
	})
	local grid = Instance.new("Frame")
	grid.Name = "SlotGrid"
	grid.Size = UDim2.fromScale(1, 0.4)
	grid.Position = UDim2.fromScale(0, 0.6)
	grid.BackgroundTransparency = 1
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromScale(0.094, 0.46)
	layout.CellPadding = UDim2.fromScale(0.0066, 0.06)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	grid.Parent = content
	for i = 1, MAX_SLOTS do
		local button = Components.button(tostring(i), Theme.Blue, function()
			local slot = currentSlot
			if slot > 0 and slot ~= i then
				Remotes.event("ManagePapa"):FireServer("move", slot, i)
				close()
			end
		end, grid)
		button.Name = "Slot" .. i
		button.LayoutOrder = i
		local constraint = button:FindFirstChildOfClass("UITextSizeConstraint")
		if constraint then
			constraint.MaxTextSize = 13
		end
		slotButtons[i] = button
	end
end

return ManageController
