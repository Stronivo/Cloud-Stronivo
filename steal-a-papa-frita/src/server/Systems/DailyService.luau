--!strict
-- Daily rewards: 7-day cycle. Missing more than DAILY_WINDOW resets the streak.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Format = require(Shared.Format)
local Papas = require(Shared.Config.Papas)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local PlotService = require(script.Parent.PlotService)
local StateService = require(script.Parent.StateService)
local Live = require(script.Parent.Parent.Util.Live)
local Notify = require(script.Parent.Parent.Util.Notify)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)

local DailyService = {}

local limiter = RateLimiter.new(2, 0.5)
local random = Random.new()
local FALLBACK_COINS = 25_000

local function claim(player: Player)
	if not limiter:allow(player) then
		return
	end
	local data = DataService.get(player)
	if not data then
		return
	end
	local now = os.time()
	local daily = data.daily
	if daily.lastClaim > 0 and now - daily.lastClaim < Economy.DAILY_COOLDOWN then
		Notify.send(player, "Vuelve más tarde para tu siguiente premio.", "bad")
		return
	end
	if daily.lastClaim > 0 and now - daily.lastClaim > Economy.DAILY_WINDOW then
		daily.streak = 0
	end
	local day = daily.streak % #Economy.DAILY + 1
	local reward = Economy.DAILY[day]
	daily.streak = day
	daily.lastClaim = now

	if reward.kind == "Coins" then
		data.coins += reward.amount
		Notify.send(
			player,
			string.format("Día %d: +%s", day, Format.coins(reward.amount)),
			"money"
		)
	elseif reward.kind == "SpeedBoost" then
		Live.speedBoostUntil[player] = math.max(Live.speedBoostUntil[player] or now, now)
			+ reward.amount
		Notify.send(
			player,
			string.format("Día %d: ¡Velocidad x2 por %d min!", day, reward.amount // 60),
			"good"
		)
	elseif reward.kind == "Papa" then
		local rares: { Papas.PapaDef } = {}
		for _, def in Papas.LIST do
			if def.rarity == "Rare" then
				table.insert(rares, def)
			end
		end
		local def = rares[random:NextInteger(1, #rares)]
		if def and PlotService.addPapa(player, def.id, false, false) then
			Notify.send(player, "Día 7: ¡" .. def.name .. " gratis!", "rare")
		else
			data.coins += FALLBACK_COINS
			Notify.send(
				player,
				"Día 7: base llena, recibes " .. Format.coins(FALLBACK_COINS),
				"money"
			)
		end
	end
	StateService.markDirty(player)
end

function DailyService.init(_self: any)
	Remotes.event("ClaimDaily").OnServerEvent:Connect(claim)
end

return DailyService
