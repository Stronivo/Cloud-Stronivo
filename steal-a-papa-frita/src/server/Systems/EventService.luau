--!strict
-- Random server events every 8-12 min, announced 30 s ahead. Client-side visuals
-- (rain, sky, banner) react to the EventAnnounce remote.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Events = require(Shared.Config.Events)
local Format = require(Shared.Format)
local Layout = require(Shared.Layout)
local Papas = require(Shared.Config.Papas)
local PapaModels = require(Shared.PapaModels)
local Remotes = require(Shared.Remotes)

local CarryService = require(script.Parent.CarryService)
local ConveyorService = require(script.Parent.ConveyorService)
local DataService = require(script.Parent.DataService)
local MapBuilder = require(script.Parent.MapBuilder)
local PlotService = require(script.Parent.PlotService)
local StateService = require(script.Parent.StateService)
local Character = require(script.Parent.Parent.Util.Character)
local Live = require(script.Parent.Parent.Util.Live)
local Notify = require(script.Parent.Parent.Util.Notify)

local EventService = {}

local SECRET_HINTS = { "behind the waterfall", "under the desert pyramid", "in the volcano crater" }
local INVASION_REWARD = 150
local random = Random.new()
local running = false
local cleanup: { () -> () } = {}

local function announce(payload: { [string]: any })
	Remotes.event("EventAnnounce"):FireAllClients(payload)
end

local function pickEvent(): Events.EventDef
	local total = 0
	for _, def in Events.LIST do
		total += def.weight
	end
	-- On a real Friday (UTC) every other event is the Viernes one.
	if Live.realFriday and random:NextNumber() < 0.5 then
		return Events.get("Viernes") :: Events.EventDef
	end
	local roll = random:NextNumber(0, total)
	for _, def in Events.LIST do
		roll -= def.weight
		if roll <= 0 then
			return def
		end
	end
	return Events.LIST[1]
end

---------------------------------------------------------------------------
-- PAPOI INVASION: wild papas run around the hub; touching one pays coins.

local function startInvasion(duration: number)
	local folder = Instance.new("Folder")
	folder.Name = "Invasion"
	folder.Parent = MapBuilder.root
	local commons: { Papas.PapaDef } = {}
	for _, def in Papas.LIST do
		if def.rarity == "Common" or def.rarity == "Uncommon" then
			table.insert(commons, def)
		end
	end
	type Wild = { model: Model, target: Vector3, caught: boolean, baseY: number }
	local wilds: { Wild } = {}
	local function randomPoint(): Vector3
		-- on the road through Home, between the bases
		return Layout.point(random:NextNumber(0, Layout.HOME_END - 20), random:NextNumber(-18, 18))
	end
	for _ = 1, Events.INVASION_COUNT do
		local def = commons[random:NextInteger(1, #commons)]
		local model = PapaModels.build(def, { scale = 0.8, effects = false })
		model.Name = "WildPapa"
		local start = randomPoint()
		local baseY = PapaModels.FOOT_OFFSET * 0.8 * def.scale
		model:PivotTo(CFrame.new(start + Vector3.new(0, baseY, 0)))
		local wild: Wild = { model = model, target = randomPoint(), caught = false, baseY = baseY }
		local root = model.PrimaryPart :: BasePart
		root.CanTouch = true
		root.Touched:Connect(function(hit)
			if wild.caught then
				return
			end
			local player = Character.playerFromPart(hit)
			local data = player and DataService.get(player)
			if not player or not data then
				return
			end
			wild.caught = true
			local reward = INVASION_REWARD
				* data.treadmillTier
				* data.treadmillTier
				* (1 + data.rebirths)
			data.coins += reward
			StateService.markDirty(player)
			Notify.send(player, "PAPOI! +" .. Format.coins(reward), "money")
			model:Destroy()
		end)
		model.Parent = folder
		table.insert(wilds, wild)
	end
	local endsAt = os.clock() + duration
	task.spawn(function()
		while os.clock() < endsAt and folder.Parent do
			task.wait(0.1)
			for _, wild in wilds do
				if not wild.caught and wild.model.Parent then
					local pivot = wild.model:GetPivot()
					local flat = Vector3.new(pivot.Position.X, 0, pivot.Position.Z)
					local toTarget = wild.target - flat
					if toTarget.Magnitude < 3 then
						wild.target = randomPoint()
					else
						local stepPos = flat + toTarget.Unit * 1.6
						local hop = math.abs(math.sin(os.clock() * 8)) * 0.8
						wild.model:PivotTo(
							CFrame.lookAt(stepPos, stepPos + toTarget)
								+ Vector3.new(0, wild.baseY + hop, 0)
						)
					end
				end
			end
		end
	end)
	table.insert(cleanup, function()
		folder:Destroy()
	end)
end

---------------------------------------------------------------------------
-- SECRET FRY: Ultimate Papa waits in a secret spot, first buyer wins.

local function startSecretFry()
	local def = Papas.get(Papas.SECRET_EVENT)
	if not def or #MapBuilder.secretSpots == 0 then
		return
	end
	local spotIndex = random:NextInteger(1, #MapBuilder.secretSpots)
	local model = PapaModels.build(def)
	model.Name = "SecretUltimate"
	model:PivotTo(
		MapBuilder.secretSpots[spotIndex] * CFrame.new(0, PapaModels.FOOT_OFFSET * def.scale - 3, 0)
	)
	PapaModels.addInfoBillboard(
		model,
		def,
		false,
		Format.coins(def.price),
		"+" .. Format.coins(def.income) .. "/s"
	)
	local sold = false
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Buy " .. Format.coins(def.price)
	prompt.ObjectText = def.name
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = model.PrimaryPart
	prompt.Triggered:Connect(function(player)
		local data = DataService.get(player)
		if sold or not data then
			return
		end
		if CarryService.isCarrying(player) then
			return
		end
		if data.coins < def.price then
			Notify.send(player, "You need " .. Format.coins(def.price), "bad")
			return
		end
		if not PlotService.freeSlot(player) then
			Notify.send(player, "Your base is full.", "bad")
			return
		end
		sold = true
		data.coins -= def.price
		local owned = PlotService.addPapa(player, def.id, false, true)
		StateService.markDirty(player)
		if owned then
			local slot = owned.slot
			model.Parent = nil
			local started = CarryService.begin(player, model, {
				kind = "bought",
				timeout = 60,
				onEnd = function()
					PlotService.setPending(player, slot, false)
					PlotService.setHidden(player, slot, false)
				end,
			})
			if not started then
				model:Destroy()
				PlotService.setPending(player, slot, false)
				PlotService.setHidden(player, slot, false)
			end
		end
		Notify.all(player.DisplayName .. " got ULTIMATE PAPA!", "rare")
	end)
	model.Parent = MapBuilder.papaFolder
	Notify.all("Hint: Ultimate Papa is " .. SECRET_HINTS[spotIndex] .. "…", "rare")
	table.insert(cleanup, function()
		if not sold and model.Parent then
			model:Destroy()
		end
	end)
end

---------------------------------------------------------------------------

function EventService.run(def: Events.EventDef)
	if running then
		return
	end
	running = true
	Live.realFriday = os.date("!*t").wday == 6
	Live.activeEvent = def.id
	Live.eventEndsAt = os.clock() + def.duration
	announce({
		phase = "start",
		id = def.id,
		duration = def.duration,
		endsAt = workspace:GetServerTimeNow() + def.duration,
	})
	StateService.markAllDirty()

	if def.id == "Viernes" then
		ConveyorService.spawn("City", "GoldenPotato", true)
	elseif def.id == "Invasion" then
		startInvasion(def.duration)
	elseif def.id == "SecretFry" then
		startSecretFry()
	end

	task.wait(def.duration)
	for _, fn in cleanup do
		pcall(fn)
	end
	table.clear(cleanup)
	Live.activeEvent = nil
	announce({ phase = "end", id = def.id })
	StateService.markAllDirty()
	running = false
end

-- Announce, wait, then run (used by the scheduler and the Studio debug command).
function EventService.trigger(id: string?, skipAnnounce: boolean?)
	if running then
		return
	end
	local def = if id then Events.get(id) else pickEvent()
	if not def then
		return
	end
	if not skipAnnounce then
		announce({
			phase = "soon",
			id = def.id,
			startsAt = workspace:GetServerTimeNow() + Events.ANNOUNCE_SECONDS,
		})
		task.wait(Events.ANNOUNCE_SECONDS)
	end
	EventService.run(def)
end

function EventService.start(_self: any)
	Live.realFriday = os.date("!*t").wday == 6
	task.spawn(function()
		while true do
			task.wait(random:NextNumber(Events.MIN_INTERVAL, Events.MAX_INTERVAL))
			local ok, err = pcall(EventService.trigger, nil, false)
			if not ok then
				warn("[EventService] " .. tostring(err))
				running = false
			end
		end
	end)
end

return EventService
