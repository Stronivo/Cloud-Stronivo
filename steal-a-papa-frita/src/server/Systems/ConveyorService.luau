--!strict
-- Conveyors: papas spawn at the start of the belt loop, ride one lap and
-- disappear. Buying (ProximityPrompt) is fully validated on the server; the bought
-- papa is reserved in the base immediately and carried there above the head.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Events = require(Shared.Config.Events)
local Format = require(Shared.Format)
local Papas = require(Shared.Config.Papas)
local Growth = require(Shared.Config.Growth)
local PapaModels = require(Shared.PapaModels)
local Rarity = require(Shared.Rarity)

local CarryService = require(script.Parent.CarryService)
local DataService = require(script.Parent.DataService)
local MapBuilder = require(script.Parent.MapBuilder)
local PlotService = require(script.Parent.PlotService)
local StateService = require(script.Parent.StateService)
local Character = require(script.Parent.Parent.Util.Character)
local Live = require(script.Parent.Parent.Util.Live)
local Notify = require(script.Parent.Parent.Util.Notify)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)

type Rider = {
	id: string,
	golden: boolean,
	model: Model,
	distance: number,
	sold: boolean,
}

type Belt = {
	world: string,
	points: { Vector3 },
	cumulative: { number }, -- distance at each point
	length: number,
	riders: { Rider },
	spawnTimer: number,
}

local MOVE_INTERVAL = 1 / 20

-- Everything sold on the belts is a Baby; it grows up in your base.
local BABY_SCALE = Growth.STAGES[1].scale

local ConveyorService = {}

local belts: { [string]: Belt } = {}
local buyLimiter = RateLimiter.new(3, 2)
local random = Random.new()

local function positionAt(belt: Belt, distance: number): CFrame
	local d = distance % belt.length
	local points = belt.points
	for i = 1, #points do
		local a = points[i]
		local b = points[i % #points + 1]
		local startD = belt.cumulative[i]
		local segment = (b - a).Magnitude
		if d <= startD + segment then
			local t = if segment > 0 then (d - startD) / segment else 0
			local position = a:Lerp(b, t)
			return CFrame.lookAt(position, position + (b - a))
		end
	end
	return CFrame.new(points[1])
end

-- Weighted rarity roll. The "Shop" belt in the base area sells every Papa.
local function rollPapa(world: string): Papas.PapaDef?
	local pool = if world == "Shop" then Papas.forShop() else Papas.forWorld(world)
	local byRarity: { [string]: { Papas.PapaDef } } = {}
	local totalWeight = 0
	for _, def in pool do
		local info = Rarity.get(def.rarity)
		if info.weight > 0 then
			if not byRarity[def.rarity] then
				byRarity[def.rarity] = {}
				totalWeight += info.weight
			end
			table.insert(byRarity[def.rarity], def)
		end
	end
	if totalWeight <= 0 then
		return nil
	end
	local roll = random:NextNumber(0, totalWeight)
	for rarityId, defs in byRarity do
		roll -= Rarity.get(rarityId).weight
		if roll <= 0 then
			return defs[random:NextInteger(1, #defs)]
		end
	end
	local _, defs = next(byRarity)
	return if defs then defs[1] else nil
end

local function removeRider(belt: Belt, rider: Rider)
	local i = table.find(belt.riders, rider)
	if i then
		table.remove(belt.riders, i)
	end
	if rider.model.Parent then
		rider.model:Destroy()
	end
end

local function tryBuy(player: Player, belt: Belt, rider: Rider)
	if not buyLimiter:allow(player) or rider.sold then
		return
	end
	local data = DataService.get(player)
	local def = Papas.get(rider.id)
	if not data or not def then
		return
	end
	local position = Character.position(player)
	local papaPosition = (rider.model.PrimaryPart :: BasePart).Position
	if not position or (position - papaPosition).Magnitude > Economy.BUY_DISTANCE then
		return
	end
	if CarryService.isCarrying(player) then
		Notify.send(player, "You're already carrying a Papa! Take it to your base.", "bad")
		return
	end
	if data.coins < def.price then
		Notify.send(player, "You need " .. Format.coins(def.price), "bad")
		return
	end
	if not PlotService.freeSlot(player) then
		Notify.send(player, "Your base is full. Buy more space!", "bad")
		return
	end

	rider.sold = true
	data.coins -= def.price
	local owned = PlotService.addPapa(player, def.id, rider.golden, true)
	if not owned then
		-- Should not happen (free slot was checked); refund.
		data.coins += def.price
		rider.sold = false
		return
	end
	StateService.markDirty(player)

	local carried = rider.model
	local i = table.find(belt.riders, rider)
	if i then
		table.remove(belt.riders, i)
	end
	carried.Parent = nil
	local slot = owned.slot
	local started = CarryService.begin(player, carried, {
		kind = "bought",
		timeout = Economy.CARRY_AUTO_DELIVER,
		onEnd = function()
			-- Bought papas always end up at home, however the carry ends.
			PlotService.setPending(player, slot, false)
			PlotService.setHidden(player, slot, false)
		end,
	})
	if not started then
		carried:Destroy()
		PlotService.setPending(player, slot, false)
		PlotService.setHidden(player, slot, false)
	end
	local info = Rarity.get(def.rarity)
	Notify.send(player, "You bought " .. def.name .. "! Take it to your base.", "good")
	if info.order >= 5 then
		Notify.all(player.DisplayName .. " got " .. def.name .. " (" .. info.label .. ")", "rare")
	end
end

function ConveyorService.spawn(world: string, id: string?, golden: boolean?): boolean
	local belt = belts[world]
	if not belt or #belt.riders >= Economy.CONVEYOR_MAX_PAPAS + 2 then
		return false
	end
	local def = if id then Papas.get(id) else rollPapa(world)
	if not def then
		return false
	end
	local isGolden = if golden ~= nil
		then golden
		else (Live.isEvent("GoldenRain") and random:NextNumber() < Events.GOLDEN_CHANCE)

	local model = PapaModels.build(def, { golden = isGolden, scale = BABY_SCALE })
	model:SetAttribute("Conveyor", world)
	local incomeValue = def.income * (if isGolden then Papas.GOLDEN_MULTIPLIER else 1)
	PapaModels.addInfoBillboard(
		model,
		def,
		isGolden,
		Format.coins(def.price),
		"+" .. Format.coins(incomeValue) .. "/s"
	)

	local rider: Rider =
		{ id = def.id, golden = isGolden, model = model, distance = 0, sold = false }

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyPrompt"
	prompt.ActionText = "Buy " .. Format.coins(def.price)
	prompt.ObjectText = def.name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Economy.BUY_DISTANCE - 2
	prompt.RequiresLineOfSight = false
	prompt.Parent = model.PrimaryPart
	prompt.Triggered:Connect(function(player)
		tryBuy(player, belt, rider)
	end)

	model:PivotTo(
		positionAt(belt, 0) * CFrame.new(0, PapaModels.FOOT_OFFSET * def.scale * BABY_SCALE, 0)
	)
	model.Parent = MapBuilder.papaFolder
	table.insert(belt.riders, rider)
	if def.rarity == "Secret" then
		Notify.all("A SECRET Papa appeared in " .. world .. "!", "rare")
	end
	return true
end

local function step(dt: number)
	for _, belt in belts do
		belt.spawnTimer -= dt
		if belt.spawnTimer <= 0 then
			belt.spawnTimer = Economy.CONVEYOR_SPAWN_INTERVAL * random:NextNumber(0.7, 1.3)
			if #belt.riders < Economy.CONVEYOR_MAX_PAPAS then
				ConveyorService.spawn(belt.world)
			end
		end
		for i = #belt.riders, 1, -1 do
			local rider = belt.riders[i]
			rider.distance += Economy.CONVEYOR_SPEED * dt
			if rider.distance >= belt.length then
				removeRider(belt, rider)
			elseif rider.model.PrimaryPart then
				local def = Papas.get(rider.id)
				local scale = if def then def.scale else 1
				rider.model:PivotTo(
					positionAt(belt, rider.distance)
						* CFrame.new(0, PapaModels.FOOT_OFFSET * scale * BABY_SCALE, 0)
				)
			end
		end
	end
end

function ConveyorService.init(_self: any)
	for world, refs in MapBuilder.conveyors do
		local cumulative = {}
		local total = 0
		for i, point in refs.points do
			cumulative[i] = total
			total += (refs.points[i % #refs.points + 1] - point).Magnitude
		end
		belts[world] = {
			world = world,
			points = refs.points,
			cumulative = cumulative,
			length = total,
			riders = {},
			spawnTimer = 1,
		}
	end
end

function ConveyorService.start(_self: any)
	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulator += dt
		if accumulator >= MOVE_INTERVAL then
			local ok, err = pcall(step, accumulator)
			accumulator = 0
			if not ok then
				warn("[ConveyorService] " .. tostring(err))
			end
		end
	end)
end

return ConveyorService
