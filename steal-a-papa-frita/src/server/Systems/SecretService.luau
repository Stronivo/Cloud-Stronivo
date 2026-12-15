--!strict
-- Secrets: Papa Frita Fantasma floats in the hidden room under the desert pyramid
-- (free to catch, once per 30 min per player) and the PAPOI! easter-egg button
-- behind the waterfall.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local Papas = require(Shared.Config.Papas)
local PapaModels = require(Shared.PapaModels)

local CarryService = require(script.Parent.CarryService)
local DataService = require(script.Parent.DataService)
local MapBuilder = require(script.Parent.MapBuilder)
local PlotService = require(script.Parent.PlotService)
local StateService = require(script.Parent.StateService)
local Notify = require(script.Parent.Parent.Util.Notify)

local FANTASMA_COOLDOWN = 30 * 60
local PAPOI_REWARD = 5_000

local SecretService = {}

local fantasmaCooldown: { [number]: number } = {} -- userId -> os.clock()
local papoiClaimed: { [number]: boolean } = {}

local function setupFantasma()
	local def = Papas.get("Fantasma")
	if not def then
		return
	end
	local model = PapaModels.build(def)
	model.Name = "SecretFantasma"
	model:PivotTo(MapBuilder.fantasmaSpot * CFrame.new(0, 1, 0))
	model.Parent = MapBuilder.root
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Atrapar"
	prompt.ObjectText = def.name
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = model.PrimaryPart
	prompt.Triggered:Connect(function(player)
		local data = DataService.get(player)
		if not data then
			return
		end
		local last = fantasmaCooldown[player.UserId]
		if last and os.clock() - last < FANTASMA_COOLDOWN then
			Notify.send(player, "El fantasma se escondió… vuelve más tarde.", "bad")
			return
		end
		if CarryService.isCarrying(player) then
			return
		end
		local owned = PlotService.addPapa(player, def.id, false, true)
		if not owned then
			Notify.send(player, "Tu base está llena.", "bad")
			return
		end
		fantasmaCooldown[player.UserId] = os.clock()
		local slot = owned.slot
		local carried = PapaModels.build(def)
		local started = CarryService.begin(player, carried, {
			kind = "found",
			timeout = 60,
			onEnd = function()
				PlotService.setPending(player, slot, false)
				PlotService.setHidden(player, slot, false)
			end,
		})
		if not started then
			carried:Destroy()
			PlotService.setPending(player, slot, false)
			PlotService.setHidden(player, slot, false)
		end
		Notify.send(player, "¡Encontraste a la " .. def.name .. "!", "rare")
	end)
end

local function setupPapoi()
	local button = MapBuilder.papoiButton
	local prompt = button:FindFirstChildOfClass("ProximityPrompt")
	if not prompt then
		return
	end
	prompt.Triggered:Connect(function(player)
		Notify.send(player, "¡PAPOI!", "papoi")
		local data = DataService.get(player)
		if data and not papoiClaimed[player.UserId] then
			papoiClaimed[player.UserId] = true
			data.coins += PAPOI_REWARD
			StateService.markDirty(player)
			Notify.send(player, "Secreto encontrado: +" .. Format.coins(PAPOI_REWARD), "money")
		end
	end)
end

function SecretService.start(_self: any)
	setupFantasma()
	setupPapoi()
end

return SecretService
