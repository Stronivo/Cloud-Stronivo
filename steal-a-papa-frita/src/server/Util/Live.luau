--!strict
-- Live server-wide modifiers (no dependencies, so any system can read them):
-- the active event and per-player temporary boosts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Events = require(Shared.Config.Events)

local Live = {
	activeEvent = nil :: string?,
	eventEndsAt = 0,
	realFriday = false,
	speedBoostUntil = {} :: { [Player]: number },
}

function Live.isEvent(id: string): boolean
	return Live.activeEvent == id and os.clock() < Live.eventEndsAt
end

function Live.coinMultiplier(): number
	if Live.isEvent("Viernes") then
		return if Live.realFriday
			then Events.REAL_FRIDAY_COIN_MULTIPLIER
			else Events.VIERNES_COIN_MULTIPLIER
	end
	return 1
end

function Live.speedMultiplier(player: Player): number
	local multiplier = 1
	if Live.isEvent("SpeedRush") then
		multiplier *= Events.SPEED_RUSH_MULTIPLIER
	end
	local boost = Live.speedBoostUntil[player]
	if boost and os.time() < boost then
		multiplier *= 2
	end
	return multiplier
end

game:GetService("Players").PlayerRemoving:Connect(function(player)
	Live.speedBoostUntil[player] = nil
end)

return Live
