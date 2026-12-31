--!strict
-- Riding maths. The server applies it; clients read it to steer and draw.
local Config = require("../Config")
local Creatures = require("../Creatures")
local Models = require("../Models")

local Riding = {}
local M = Config.Mount

export type Mode = "ground" | "air" | "water"
export type Air = "dive" | "lift" | nil

function Riding.limits(kind: string)
	return assert(Creatures[kind].mount, kind .. " cannot be ridden")
end

-- Height of the rider's root above the mount's centre, and above the ground.
function Riding.perch(kind: string): (number, number)
	local mount = Riding.limits(kind)
	local above = mount.seat + M.SitHeight
	return above, above + Models.Creatures[kind].ground
end

-- Trust grows with the distance covered together.
local STEPS = { 0, 60, 180, 400, 800 }
Riding.TopBond = #STEPS
Riding.Gifts = {
	"Answers your whistle.",
	"Comes back sooner when you call again.",
	"Keeps going a fifth longer.",
	"Warns you when a stringless is near.",
	"Will catch you if you fall.",
}

-- Bond level, and how far along it is to the next one (0 to 1).
function Riding.bond(trust: number): (number, number)
	local level = 1
	while level < #STEPS and trust >= STEPS[level + 1] do
		level += 1
	end
	if level == #STEPS then
		return level, 1
	end
	return level, (trust - STEPS[level]) / (STEPS[level + 1] - STEPS[level])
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
function Riding.effort(mode: Mode, boost: boolean, moving: boolean, lungs: number, air: Air): number
	if mode == "air" and air then
		-- falling and rising air both carry the animal for free
		return M.GlideRegen
	end
	local cost = if boost and moving then M.BoostCost elseif mode == "air" then M.FlyCost else 0
	return if cost > 0 then -cost * (1 - lungs) else M.Regen
end

-- Height turned into speed. `lean` is how steeply it moves: -1 straight down,
-- 1 straight up. A dive fills the store, level flight lets it leak away and a
-- climb spends it.
function Riding.momentum(store: number, lean: number, dt: number): number
	local change = if lean < -0.2 then -lean * 0.95 elseif lean > 0.15 then -0.3 - lean * 0.9 else -0.16
	return math.clamp(store + change * dt, 0, 1)
end

function Riding.airSpeed(base: number, store: number): number
	return base * (1 + M.DiveGain * store)
end

-- Radians per second the flight path can bend. Fast fliers need wide turns.
function Riding.turnRate(speed: number): number
	return math.clamp(2.9 - speed * 0.021, 1.15, 2.6)
end

-- What bonds are worth.
function Riding.callWait(level: number): number
	return if level >= 2 then M.CallCooldown / 2 else M.CallCooldown
end

function Riding.stamina(kind: string, level: number): number
	return math.floor(Riding.limits(kind).stamina * (if level >= 3 then 1.2 else 1))
end

return Riding
