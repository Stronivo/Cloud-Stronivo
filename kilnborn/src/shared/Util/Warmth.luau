--!strict
-- How warm the small one is. Rain takes it, a fire gives it back, and somebody
-- close by slows the loss. Plain numbers, so the walk can be tested on paper.
local Config = require("../Config")

local Warmth = {}
local C = Config.Company

-- distances in studs; `dry` while the shawl has not soaked through
export type Around = { fire: number, owner: number, carried: boolean, dry: boolean? }

function Warmth.step(warmth: number, around: Around, dt: number): number
	local change: number
	if around.fire < C.FireReach then
		change = C.FireGain
	else
		change = -C.RainLoss
		if around.carried then
			change *= C.CarriedShare
		elseif around.owner < C.NearReach then
			change *= C.NearShare
		end
		if around.dry then
			change *= C.DryShare
		end
	end
	return math.clamp(warmth + change * dt, 0, C.Full)
end

-- Cold legs are slow legs.
function Warmth.speed(warmth: number): number
	return C.Speed * (0.55 + 0.45 * warmth / C.Full)
end

return Warmth
