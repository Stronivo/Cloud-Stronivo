--!strict
-- Bases: plot assignment, papa models on slots, Collect pad, laser Lock, base
-- upgrades and colour. Owns the mapping data.papas <-> slot models.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Format = require(Shared.Format)
local Growth = require(Shared.Config.Growth)
local Papas = require(Shared.Config.Papas)
local Rarity = require(Shared.Rarity)
local PapaModels = require(Shared.PapaModels)
local Remotes = require(Shared.Remotes)
local Types = require(Shared.Types)
local Upgrades = require(Shared.Config.Upgrades)

local DataService = require(script.Parent.DataService)
local MapBuilder = require(script.Parent.MapBuilder)
local Base = require(script.Parent.Parent.Map.Base)
local StateService = require(script.Parent.StateService)
local Signal = require(Shared.Signal)
local Character = require(script.Parent.Parent.Util.Character)
local Notify = require(script.Parent.Parent.Util.Notify)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)

type OwnedPapa = Types.OwnedPapa

type PlotState = {
	index: number,
	owner: Player,
	models: { [number]: Model }, -- slot -> model
	hidden: { [number]: boolean }, -- slot -> hidden (being carried / stolen)
	pending: { [number]: boolean }, -- slot -> not yet delivered (no income)
	lockedUntil: number,
	lockCooldownUntil: number,
	protectedUntil: number,
	collectDebounce: number,
}

local PlotService = {
	PapaAdded = Signal.new() :: Signal.Signal<Player, OwnedPapa>,
	PapaRemoved = Signal.new() :: Signal.Signal<Player, OwnedPapa>,
}

local byPlayer: { [Player]: PlotState } = {}
local byIndex: { [number]: PlotState } = {}

local SLOT_FREE = Color3.fromRGB(255, 244, 222)
local SLOT_LOCKED = Color3.fromRGB(120, 110, 100)

---------------------------------------------------------------------------
-- Queries

function PlotService.stateOf(player: Player): PlotState?
	return byPlayer[player]
end

function PlotService.plotIndexOf(player: Player): number?
	local state = byPlayer[player]
	return if state then state.index else nil
end

function PlotService.ownerOf(index: number): Player?
	local state = byIndex[index]
	return if state then state.owner else nil
end

function PlotService.isLocked(index: number): boolean
	local state = byIndex[index]
	return state ~= nil and os.clock() < state.lockedUntil
end

function PlotService.isProtected(index: number): boolean
	local state = byIndex[index]
	return state ~= nil and os.clock() < state.protectedUntil
end

function PlotService.isPending(player: Player, slot: number): boolean
	local state = byPlayer[player]
	return state ~= nil and state.pending[slot] == true
end

function PlotService.isHidden(player: Player, slot: number): boolean
	local state = byPlayer[player]
	return state ~= nil and state.hidden[slot] == true
end

function PlotService.slotModel(player: Player, slot: number): Model?
	local state = byPlayer[player]
	return if state then state.models[slot] else nil
end

function PlotService.findOwned(data: Types.PlayerData, slot: number): (OwnedPapa?, number?)
	for i, owned in data.papas do
		if owned.slot == slot then
			return owned, i
		end
	end
	return nil, nil
end

function PlotService.freeSlot(player: Player): number?
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local used: { [number]: boolean } = {}
	for _, owned in data.papas do
		used[owned.slot] = true
	end
	for slot = 1, Upgrades.slotCount(data.upgrades.Slots) do
		if not used[slot] then
			return slot
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Slot models

local function slotCFrame(plotIndex: number, slot: number, scale: number): CFrame
	local slotPart = MapBuilder.plots[plotIndex].slots[slot]
	local plotCf = MapBuilder.plots[plotIndex].cframe
	local facing = plotCf.Rotation -- papas look towards the entrance / hub
	return CFrame.new(slotPart.Position + Vector3.new(0, 0.2 + PapaModels.FOOT_OFFSET * scale, 0))
		* facing
end

-- Floating tag over a displayed Papa: name (rarity colour), income per second and
-- the cash waiting to be collected ("Amount", updated by updateStoredText).
local function stageText(growth: number): string
	local stage = Growth.stage(growth)
	local left = Growth.nextIn(growth)
	return if left then stage.label .. "  ·  grows in " .. Format.time(left) else stage.label
end

local function addStoredBillboard(model: Model, def: Papas.PapaDef, golden: boolean, growth: number)
	local root = model.PrimaryPart :: BasePart
	local info = Rarity.get(def.rarity)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Stored"
	local stage = Growth.stage(growth)
	gui.Size = UDim2.fromOffset(160, 80)
	gui.StudsOffsetWorldSpace = Vector3.new(
		0,
		(PapaModels.HEIGHT - PapaModels.FOOT_OFFSET) * def.scale * stage.scale + 1.2,
		0
	)
	gui.MaxDistance = 60
	gui.LightInfluence = 0
	gui.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = gui
	local order = 0
	local function line(name: string, text: string, color: Color3, height: number)
		local label = Instance.new("TextLabel")
		label.Name = name
		order += 1
		label.LayoutOrder = order
		label.Size = UDim2.new(1, 0, 0, height)
		label.BackgroundTransparency = 1
		label.FontFace =
			Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = text
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = Color3.fromRGB(30, 25, 40)
		stroke.Parent = label
		label.Parent = gui
	end
	local income = def.income * (if golden then Papas.GOLDEN_MULTIPLIER else 1) * stage.income
	line("Title", (if golden then "Golden " else "") .. def.name, info.color, 20)
	line("Stage", stageText(growth), stage.color, 16)
	line("Income", "+" .. Format.coins(income) .. "/s", Color3.fromRGB(140, 255, 140), 18)
	line("Amount", "$0", Color3.fromRGB(255, 215, 70), 22)
end

-- Occupied pedestals glow in the Papa's rarity colour.
local function paintSlot(index: number, slot: number, def: Papas.PapaDef?)
	local slotPart = MapBuilder.plots[index].slots[slot]
	if not slotPart then
		return
	end
	if def then
		slotPart.Color = Rarity.get(def.rarity).color
		slotPart.Material = Enum.Material.Neon
		slotPart.Transparency = 0.15
	else
		slotPart.Color = SLOT_FREE
		slotPart.Material = Enum.Material.Marble
		slotPart.Transparency = 0
	end
end

local function addStealPrompt(model: Model, plotIndex: number, slot: number)
	local root = model.PrimaryPart :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "StealPrompt"
	prompt.ActionText = "Steal"
	prompt.ObjectText = "Someone else's Papa"
	prompt.HoldDuration = Economy.STEAL_HOLD_SECONDS
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt:SetAttribute("PlotIndex", plotIndex)
	prompt:SetAttribute("Slot", slot)
	prompt.Parent = root
end

-- Owner-only "Manage" prompt: opens the Manage window on the owner's client (the
-- client hides it from everybody else; the server validates every action anyway).
local function addManagePrompt(model: Model, slot: number)
	local root = model.PrimaryPart :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ManagePrompt"
	prompt.ActionText = "Manage"
	prompt.ObjectText = "Sell, release or move"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt:SetAttribute("Slot", slot)
	prompt.Parent = root
end

local function renderSlot(state: PlotState, owned: OwnedPapa)
	local existing = state.models[owned.slot]
	if existing then
		existing:Destroy()
		state.models[owned.slot] = nil
	end
	local def = Papas.get(owned.id)
	if not def then
		return
	end
	local stage = Growth.stage(owned.growth)
	local model = PapaModels.build(def, { golden = owned.golden, scale = stage.scale })
	model.Name = string.format("P%d_S%d", state.index, owned.slot)
	model:SetAttribute("OwnerId", state.owner.UserId)
	model:SetAttribute("PlotIndex", state.index)
	model:SetAttribute("Slot", owned.slot)
	model:SetAttribute("Anim", def.anim)
	model:PivotTo(slotCFrame(state.index, owned.slot, def.scale * stage.scale))
	model:SetAttribute("Stage", Growth.stageIndex(owned.growth))
	addStoredBillboard(model, def, owned.golden, owned.growth)
	addStealPrompt(model, state.index, owned.slot)
	addManagePrompt(model, owned.slot)
	-- only babies can be stolen
	local prompt = (model.PrimaryPart :: BasePart):FindFirstChild("StealPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = Growth.stealable(owned.growth)
	end
	paintSlot(state.index, owned.slot, def)
	model.Parent = MapBuilder.papaFolder
	state.models[owned.slot] = model
	PlotService.setHidden(state.owner, owned.slot, state.hidden[owned.slot] == true)
end

function PlotService.setHidden(player: Player, slot: number, hidden: boolean)
	local state = byPlayer[player]
	if not state then
		return
	end
	state.hidden[slot] = if hidden then true else nil
	local model = state.models[slot]
	if model then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
				local base = d:GetAttribute("BaseTransparency")
				if base == nil then
					d:SetAttribute("BaseTransparency", d.Transparency)
					base = d.Transparency
				end
				d.Transparency = if hidden then 1 else base :: number
			elseif
				d:IsA("ProximityPrompt")
				or d:IsA("BillboardGui")
				or d:IsA("ParticleEmitter")
				or d:IsA("Fire")
				or d:IsA("Sparkles")
				or d:IsA("PointLight")
				or d:IsA("Beam")
			then
				(d :: any).Enabled = not hidden
			end
		end
	end
end

function PlotService.setPending(player: Player, slot: number, pending: boolean)
	local state = byPlayer[player]
	if state then
		state.pending[slot] = if pending then true else nil
	end
end

local function refreshSlotVisuals(state: PlotState)
	local data = DataService.get(state.owner)
	local count = if data then Upgrades.slotCount(data.upgrades.Slots) else Upgrades.BASE_SLOTS
	local occupied: { [number]: Papas.PapaDef } = {}
	if data then
		for _, owned in data.papas do
			local def = Papas.get(owned.id)
			if def then
				occupied[owned.slot] = def
			end
		end
	end
	for i, slotPart in MapBuilder.plots[state.index].slots do
		if occupied[i] then
			paintSlot(state.index, i, occupied[i])
		else
			local unlocked = i <= count
			slotPart.Color = if unlocked then SLOT_FREE else SLOT_LOCKED
			slotPart.Material = Enum.Material.Marble
			slotPart.Transparency = if unlocked then 0 else 0.6
		end
	end
end

-- Prestige level 0..4 from the total of all upgrade levels: the base visibly grows.
local PRESTIGE_THRESHOLDS = { 2, 6, 12, 18 }

local function prestigeLevel(data: Types.PlayerData): number
	local total = 0
	for _, level in data.upgrades :: any do
		if type(level) == "number" then
			total += level
		end
	end
	local result = 0
	for i, threshold in PRESTIGE_THRESHOLDS do
		if total >= threshold then
			result = i
		end
	end
	return result
end

local function refreshPrestige(index: number, data: Types.PlayerData?)
	local plot = MapBuilder.plots[index]
	if not plot then
		return
	end
	local level = if data then prestigeLevel(data) else 0
	local color = if data
		then (Economy.BASE_COLORS[data.baseColor] or Economy.BASE_COLORS[1])
		else Economy.BASE_COLORS[1]
	if
		plot.model:GetAttribute("Prestige") == level
		and plot.model:GetAttribute("PrestigeColor") == color
	then
		return
	end
	plot.model:SetAttribute("Prestige", level)
	plot.model:SetAttribute("PrestigeColor", color)
	Base.applyPrestige(plot, level, color)
end

local function applyBaseColor(index: number, colorIndex: number)
	local color = Economy.BASE_COLORS[colorIndex] or Economy.BASE_COLORS[1]
	for _, accent in MapBuilder.plots[index].accents do
		if accent.Name == "Accent" then
			accent.Color = color
		end
	end
	local owner = byIndex[index]
	refreshPrestige(index, if owner then DataService.get(owner.owner) else nil)
end

local function setSign(index: number, text: string)
	local model = MapBuilder.plots[index].model
	local signPart = model:FindFirstChild("NameSign", true)
	if signPart then
		for _, d in signPart:GetDescendants() do
			if d:IsA("TextLabel") then
				d.Text = text
			end
		end
	end
end

---------------------------------------------------------------------------
-- Mutations (server-authoritative)

-- Adds a papa to the player's base. Returns nil if there is no free slot.
function PlotService.addPapa(
	player: Player,
	id: string,
	golden: boolean,
	pending: boolean?,
	growth: number?
): OwnedPapa?
	local data = DataService.get(player)
	local state = byPlayer[player]
	if not data or not state or not Papas.get(id) then
		return nil
	end
	local slot = PlotService.freeSlot(player)
	if not slot then
		return nil
	end
	local owned: OwnedPapa =
		{ slot = slot, id = id, golden = golden, stored = 0, growth = growth or 0 }
	table.insert(data.papas, owned)
	data.index[id] = true
	if pending then
		state.pending[slot] = true
		state.hidden[slot] = true
	end
	renderSlot(state, owned)
	StateService.markDirty(player)
	PlotService.PapaAdded:Fire(player, owned)
	return owned
end

-- Removes the papa in `slot` and returns it (its stored coins are lost).
function PlotService.removePapa(player: Player, slot: number): OwnedPapa?
	local data = DataService.get(player)
	local state = byPlayer[player]
	if not data or not state then
		return nil
	end
	local owned, i = PlotService.findOwned(data, slot)
	if not owned or not i then
		return nil
	end
	table.remove(data.papas, i)
	local model = state.models[slot]
	if model then
		model:Destroy()
	end
	state.models[slot] = nil
	state.hidden[slot] = nil
	state.pending[slot] = nil
	paintSlot(state.index, slot, nil)
	StateService.markDirty(player)
	PlotService.PapaRemoved:Fire(player, owned)
	return owned
end

function PlotService.updateStoredText(player: Player, owned: OwnedPapa)
	local state = byPlayer[player]
	local model = state and state.models[owned.slot]
	if not model then
		return
	end
	local gui = (model.PrimaryPart :: BasePart):FindFirstChild("Stored")
	local label = gui and gui:FindFirstChild("Amount")
	if label and label:IsA("TextLabel") then
		label.Text = Format.coins(owned.stored)
	end
	local stageLabel = gui and gui:FindFirstChild("Stage")
	if stageLabel and stageLabel:IsA("TextLabel") then
		stageLabel.Text = stageText(owned.growth)
	end
end

-- A papa reached a new growth stage: rebuild it bigger and celebrate.
function PlotService.grew(player: Player, owned: OwnedPapa)
	local state = byPlayer[player]
	if not state then
		return
	end
	renderSlot(state, owned)
	local def = Papas.get(owned.id)
	local stage = Growth.stage(owned.growth)
	local model = state.models[owned.slot]
	if def and model then
		Remotes.event("PapaGrew"):FireClient(player, {
			slot = owned.slot,
			stage = stage.label,
			name = def.name,
			position = model:GetPivot().Position,
		})
		Notify.send(player, def.name .. " grew into a " .. stage.id .. "!", "good")
	end
end

local function collect(player: Player)
	local data = DataService.get(player)
	local state = byPlayer[player]
	if not data or not state then
		return
	end
	if os.clock() < state.collectDebounce then
		return
	end
	state.collectDebounce = os.clock() + 1
	local total = 0
	for _, owned in data.papas do
		if owned.stored > 0 then
			total += owned.stored
			owned.stored = 0
			PlotService.updateStoredText(player, owned)
		end
	end
	if total <= 0 then
		return
	end
	total = math.floor(total * Upgrades.collectMultiplier(data.upgrades.CollectMultiplier))
	data.coins += total
	data.totalEarned += total
	StateService.markDirty(player)
	Notify.send(player, "+" .. Format.coins(total), "money")
end

local DOOR_TWEEN = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Lock visuals: red laser walls round the yard and the gate leaves slide shut.
local function setLasers(index: number, on: boolean)
	local plot = MapBuilder.plots[index]
	for _, laser in plot.lasers do
		laser.Transparency = if on then 0.72 else 1
	end
	for _, door in plot.doors do
		local target = door:GetAttribute(if on then "ClosedCFrame" else "OpenCFrame")
		if typeof(target) == "CFrame" then
			TweenService:Create(door, DOOR_TWEEN, { CFrame = target }):Play()
		end
	end
	plot.model:SetAttribute("Locked", on)
end

local function activateLock(player: Player)
	local data = DataService.get(player)
	local state = byPlayer[player]
	if not data or not state then
		return
	end
	local now = os.clock()
	if now < state.lockedUntil then
		Notify.send(player, "The lock is already on.", "info")
		return
	end
	if now < state.lockCooldownUntil then
		Notify.send(
			player,
			string.format("Lock ready in %ds", math.ceil(state.lockCooldownUntil - now)),
			"bad"
		)
		return
	end
	local duration = Upgrades.lockSeconds(data.upgrades.LockDuration)
	state.lockedUntil = now + duration
	state.lockCooldownUntil = now + duration + Economy.LOCK_COOLDOWN
	local model = MapBuilder.plots[state.index].model
	model:SetAttribute("LockedUntil", workspace:GetServerTimeNow() + duration)
	model:SetAttribute(
		"LockCooldownUntil",
		workspace:GetServerTimeNow() + duration + Economy.LOCK_COOLDOWN
	)
	setLasers(state.index, true)
	Notify.send(player, string.format("Base locked for %ds!", duration), "good")
	local index = state.index
	task.delay(duration, function()
		if byIndex[index] == state then
			setLasers(index, false)
		end
	end)
end

local buyUpgradeLimiter = RateLimiter.new(4, 2)
local colorLimiter = RateLimiter.new(3, 1)
local lockLimiter = RateLimiter.new(3, 1)
local manageLimiter = RateLimiter.new(4, 1)

---------------------------------------------------------------------------
-- Papa management: sell, release, move (swap) — fully validated here.

-- A slot can be managed only when its Papa sits in the base: not being carried
-- home (pending), not hidden by a steal in progress.
local function slotIsFree(state: PlotState, slot: number): boolean
	return not state.pending[slot] and not state.hidden[slot]
end

local function paySlot(data: Types.PlayerData, owned: OwnedPapa, extra: number): number
	local total = math.floor(owned.stored) + extra
	if total > 0 then
		data.coins += total
		data.totalEarned += total
	end
	return total
end

local function sellOrRelease(player: Player, slot: number, sell: boolean)
	local data = DataService.get(player)
	local state = byPlayer[player]
	if not data or not state or not slotIsFree(state, slot) then
		Notify.send(player, "That Papa is busy right now.", "bad")
		return
	end
	local owned = PlotService.findOwned(data, slot)
	local def = owned and Papas.get(owned.id)
	if not owned or not def then
		return
	end
	local value = if sell
		then Economy.sellValue(def.price, def.income, Growth.stageIndex(owned.growth), owned.golden)
		else 0
	local paid = paySlot(data, owned, value)
	PlotService.removePapa(player, slot)
	StateService.markDirty(player)
	if sell then
		Notify.send(player, string.format("Sold %s for %s", def.name, Format.coins(paid)), "money")
	else
		Notify.send(
			player,
			if paid > 0
				then string.format(
					"%s was set free (+%s stored cash)",
					def.name,
					Format.coins(paid)
				)
				else def.name .. " was set free",
			"info"
		)
	end
end

local function movePapa(player: Player, slot: number, target: number)
	local data = DataService.get(player)
	local state = byPlayer[player]
	if not data or not state or slot == target then
		return
	end
	if target < 1 or target > Upgrades.slotCount(data.upgrades.Slots) then
		Notify.send(player, "That slot is locked. Buy More Space!", "bad")
		return
	end
	if not slotIsFree(state, slot) or not slotIsFree(state, target) then
		Notify.send(player, "That Papa is busy right now.", "bad")
		return
	end
	local a = PlotService.findOwned(data, slot)
	if not a then
		return
	end
	local b = PlotService.findOwned(data, target)
	-- clear both pedestals, swap the slot numbers, draw them again
	for _, s in { slot, target } do
		local model = state.models[s]
		if model then
			model:Destroy()
		end
		state.models[s] = nil
		paintSlot(state.index, s, nil)
	end
	a.slot = target
	if b then
		b.slot = slot
	end
	renderSlot(state, a)
	if b then
		renderSlot(state, b)
	end
	StateService.markDirty(player)
end

local function onManage(player: Player, action: unknown, slot: unknown, target: unknown)
	if not manageLimiter:allow(player) then
		return
	end
	if type(action) ~= "string" or type(slot) ~= "number" or slot ~= math.floor(slot) then
		return
	end
	if action == "sell" or action == "release" then
		sellOrRelease(player, slot, action == "sell")
	elseif action == "move" and type(target) == "number" and target == math.floor(target) then
		movePapa(player, slot, target)
	end
end

local function buyUpgrade(player: Player, upgradeId: unknown)
	if not buyUpgradeLimiter:allow(player) or type(upgradeId) ~= "string" then
		return
	end
	local def = Upgrades.get(upgradeId)
	local data = DataService.get(player)
	if not def or not data then
		return
	end
	local levels = data.upgrades :: any
	local level = levels[def.id] :: number
	if level >= def.maxLevel then
		Notify.send(player, "Already maxed out!", "info")
		return
	end
	local cost = def.cost(level)
	if data.coins < cost then
		Notify.send(player, "Not enough cash.", "bad")
		return
	end
	data.coins -= cost
	levels[def.id] = level + 1
	local state = byPlayer[player]
	if state then
		if def.id == "Slots" then
			refreshSlotVisuals(state)
		end
		local before = MapBuilder.plots[state.index].model:GetAttribute("Prestige")
		refreshPrestige(state.index, data)
		if MapBuilder.plots[state.index].model:GetAttribute("Prestige") ~= before then
			Notify.send(player, "Your base got an upgrade look!", "rare")
		end
	end
	StateService.markDirty(player)
	Notify.send(player, string.format("%s level %d", def.name, level + 1), "good")
end

---------------------------------------------------------------------------
-- Lifecycle

local function assign(player: Player, data: Types.PlayerData)
	if byPlayer[player] then
		return
	end
	local index: number? = nil
	for i = 1, #MapBuilder.plots do
		if not byIndex[i] then
			index = i
			break
		end
	end
	if not index then
		warn("[PlotService] no free base for " .. player.Name)
		return
	end
	local state: PlotState = {
		index = index,
		owner = player,
		models = {},
		hidden = {},
		pending = {},
		lockedUntil = 0,
		lockCooldownUntil = 0,
		protectedUntil = os.clock() + Economy.NEW_PLAYER_PROTECTION,
		collectDebounce = 0,
	}
	byPlayer[player] = state
	byIndex[index] = state
	player:SetAttribute("PlotIndex", index)
	local model = MapBuilder.plots[index].model
	model:SetAttribute("OwnerId", player.UserId)
	model:SetAttribute(
		"ProtectedUntil",
		workspace:GetServerTimeNow() + Economy.NEW_PLAYER_PROTECTION
	)
	setSign(index, string.upper(player.DisplayName) .. "'S BASE")
	applyBaseColor(index, data.baseColor)
	refreshSlotVisuals(state)
	for _, owned in data.papas do
		renderSlot(state, owned)
	end
	-- Spawn at your own base the first time
	local function onCharacter(character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if root and root:IsA("BasePart") and byPlayer[player] == state then
			task.wait()
			character:PivotTo(MapBuilder.plots[index].spawn)
		end
	end
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)
end

local function unassign(player: Player)
	local state = byPlayer[player]
	if not state then
		return
	end
	for _, model in state.models do
		model:Destroy()
	end
	byPlayer[player] = nil
	byIndex[state.index] = nil
	setLasers(state.index, false)
	setSign(state.index, "AVAILABLE")
	refreshPrestige(state.index, nil)
	local model = MapBuilder.plots[state.index].model
	model:SetAttribute("OwnerId", nil)
	model:SetAttribute("LockedUntil", nil)
	model:SetAttribute("ProtectedUntil", nil)
	for _, slotPart in MapBuilder.plots[state.index].slots do
		slotPart.Color = SLOT_FREE
		slotPart.Material = Enum.Material.Marble
		slotPart.Transparency = 0
	end
end

function PlotService.init(_self: any)
	DataService.ProfileLoaded:Connect(assign)
	DataService.ProfileReleasing:Connect(unassign)

	Remotes.event("BuyUpgrade").OnServerEvent:Connect(buyUpgrade)
	Remotes.event("ManagePapa").OnServerEvent:Connect(onManage)
	Remotes.event("ToggleLock").OnServerEvent:Connect(function(player)
		if lockLimiter:allow(player) then
			activateLock(player)
		end
	end)
	Remotes.event("SetBaseColor").OnServerEvent:Connect(function(player, colorIndex: unknown)
		if not colorLimiter:allow(player) or type(colorIndex) ~= "number" then
			return
		end
		local data = DataService.get(player)
		local state = byPlayer[player]
		local index = math.floor(colorIndex)
		if data and state and Economy.BASE_COLORS[index] then
			data.baseColor = index
			applyBaseColor(state.index, index)
		end
	end)
end

function PlotService.start(_self: any)
	for index, plot in MapBuilder.plots do
		-- Collect pad
		plot.collect.Touched:Connect(function(hit)
			local player = Character.playerFromPart(hit)
			if player and byIndex[index] and byIndex[index].owner == player then
				collect(player)
			end
		end)
		-- Lock button
		local lockPrompt = Instance.new("ProximityPrompt")
		lockPrompt.ActionText = "Lock base"
		lockPrompt.ObjectText = "Security"
		lockPrompt.MaxActivationDistance = 10
		lockPrompt.RequiresLineOfSight = false
		lockPrompt.Parent = plot.lockButton
		lockPrompt.Triggered:Connect(function(player)
			if byIndex[index] and byIndex[index].owner == player and lockLimiter:allow(player) then
				activateLock(player)
			end
		end)
		-- Upgrade station opens the client window
		local upgradePrompt = Instance.new("ProximityPrompt")
		upgradePrompt.ActionText = "Open"
		upgradePrompt.ObjectText = "Upgrades"
		upgradePrompt.MaxActivationDistance = 10
		upgradePrompt.RequiresLineOfSight = false
		upgradePrompt.Parent = plot.upgradeStation
		-- Lasers kill intruders while locked
		for _, laser in plot.lasers do
			laser.Touched:Connect(function(hit)
				if not PlotService.isLocked(index) then
					return
				end
				local player = Character.playerFromPart(hit)
				local state = byIndex[index]
				if player and state and state.owner ~= player then
					local humanoid = Character.humanoid(player)
					if humanoid then
						humanoid.Health = 0
						Notify.send(player, "Zap! The security field got you.", "bad")
					end
				end
			end)
		end
	end
end

return PlotService
