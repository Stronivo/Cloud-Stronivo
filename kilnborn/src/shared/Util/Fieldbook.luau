--!strict
-- Knowing an animal comes from seeing it do different things, not from killing
-- many of it. One sight: seen. Two: known. Three, or its trust: understood.
local Creatures = require("../Creatures")
local Types = require("../Types")

local Fieldbook = { XP = 6 }

Fieldbook.Ranks = { "Seen", "Known", "Understood" }
Fieldbook.Sights = {
	rest = "at rest",
	roam = "on the move",
	hunt = "in a temper",
	flee = "taking fright",
	settle = "eating from your hand",
	night = "after dark",
	fall = "beaten",
	bond = "under your saddle",
}

-- What an onlooker learns from a creature in this state, if anything.
function Fieldbook.sight(state: string, night: boolean): string?
	if state == "chase" or state == "windup" or state == "attack" then
		return "hunt"
	elseif state == "flee" or state == "settle" then
		return state
	elseif state == "idle" or state == "wander" or state == "return" then
		return if night then "night" elseif state == "idle" then "rest" else "roam"
	end
	return nil
end

function Fieldbook.rank(profile: Types.Profile, kind: string): number
	local seen = profile.lore[kind]
	if not seen then
		return 0
	elseif seen.bond then
		return 3
	end
	local count = 0
	for _ in seen do
		count += 1
	end
	return math.min(3, count)
end

-- Notes a sight down. True when it was new.
function Fieldbook.note(profile: Types.Profile, kind: string, sight: string): boolean
	if not Creatures[kind] or not (Fieldbook.Sights :: any)[sight] then
		return false
	end
	local seen = profile.lore[kind]
	if not seen then
		seen = {}
		profile.lore[kind] = seen
	end
	if seen[sight] then
		return false
	end
	seen[sight] = true
	return true
end

return Fieldbook
