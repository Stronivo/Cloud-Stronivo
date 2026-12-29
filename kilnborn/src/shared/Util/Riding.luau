--!strict
-- Riding maths. The server applies it; clients read it to steer and draw.
local Config = require("../Config")
local Creatures = require("../Creatures")
local Models = require("../Models")

local Riding = {}
local M = Config.Mount

export type Mode = "ground" | "air" | "water"

function Riding.limits(kind: string)
	return assert(Creatures[kind].mount, kind .. " cannot be ridden")
end

-- Height of the rider's root above the mount's centre, and above the ground.
function Riding.perch(kind: string): (number, number)
	local mount = Riding.limits(kind)
	local above = mount.seat + M.SitHeight
	return above, above + Models.Creatures[kind].ground
end

function Riding.treatsNeeded(softVoice: number): number
	return math.max(1, M.BondNeeded - softVoice)
end

-- `reins` is the True Reins bonus, 0.07 per rank.
function Riding.speed(kind: string, mode: Mode, boost: boolean, reins: number): number
	local mount = Riding.limits(kind)
	local top = if mode == "air" then mount.fly elseif mode == "water" then mount.swim else mount.walk
	local easy = if mode == "ground"
		then math.max(math.min(top, M.TrotFloor), top * M.Cruise)
		else top * M.Cruise
	return (if boost then top else easy) * (1 + reins)
end

-- Stamina change per second. `lungs` is the Deep Lungs saving.
function Riding.effort(mode: Mode, boost: boolean, moving: boolean, lungs: number): number
	local cost = if boost and moving then M.BoostCost elseif mode == "air" then M.FlyCost else 0
	return if cost > 0 then -cost * (1 - lungs) else M.Regen
end

return Riding
