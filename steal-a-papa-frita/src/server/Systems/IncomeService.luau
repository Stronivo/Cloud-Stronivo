--!strict
-- Passive income: every second each delivered papa adds coins to its slot's storage.
-- Offline earnings are granted once on join.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Format = require(Shared.Format)
local Papas = require(Shared.Config.Papas)
local Growth = require(Shared.Config.Growth)
local Upgrades = require(Shared.Config.Upgrades)

local DataService = require(script.Parent.DataService)
local PlotService = require(script.Parent.PlotService)
local StateService = require(script.Parent.StateService)
local Live = require(script.Parent.Parent.Util.Live)
local Notify = require(script.Parent.Parent.Util.Notify)

local IncomeService = {}

local function tick()
	local coinMultiplier = Live.coinMultiplier()
	for player, data in DataService.loadedPlayers() do
		local rebirthMultiplier = Economy.incomeMultiplier(data.rebirths)
		for _, owned in data.papas do
			if not PlotService.isPending(player, owned.slot) then
				local def = Papas.get(owned.id)
				if def then
					local before = Growth.stageIndex(owned.growth)
					owned.growth += Economy.INCOME_TICK
					local stage = Growth.stage(owned.growth)
					if Growth.stageIndex(owned.growth) ~= before then
						PlotService.grew(player, owned)
					end
					local perSecond = def.income
						* stage.income
						* (if owned.golden then Papas.GOLDEN_MULTIPLIER else 1)
						* rebirthMultiplier
						* coinMultiplier
					local cap = Economy.slotStorageCap(
						def.income,
						stage.income,
						if owned.golden then Papas.GOLDEN_MULTIPLIER else 1,
						rebirthMultiplier
					)
					owned.stored = math.min(
						owned.stored + perSecond * Economy.INCOME_TICK,
						math.max(cap, perSecond)
					)
					PlotService.updateStoredText(player, owned)
				end
			end
		end
	end
end

function IncomeService.init(_self: any)
	DataService.ProfileLoaded:Connect(function(player, data)
		local offlineCap = Upgrades.offlineSeconds(data.upgrades.OfflineEarnings)
		if offlineCap <= 0 then
			return
		end
		local away = math.clamp(os.time() - data.lastOnline, 0, offlineCap)
		if away < 60 then
			return
		end
		local earned = math.floor(StateService.incomePerSecond(data) * away * Upgrades.OFFLINE_RATE)
		if earned > 0 then
			data.coins += earned
			data.totalEarned += earned
			StateService.markDirty(player)
			task.delay(3, function()
				Notify.send(player, "Your night fryer earned " .. Format.coins(earned), "money")
			end)
		end
	end)
end

function IncomeService.start(_self: any)
	task.spawn(function()
		while true do
			task.wait(Economy.INCOME_TICK)
			local ok, err = pcall(tick)
			if not ok then
				warn("[IncomeService] " .. tostring(err))
			end
		end
	end)
end

return IncomeService
