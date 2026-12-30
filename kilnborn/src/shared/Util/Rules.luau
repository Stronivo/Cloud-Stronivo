--!strict
-- Pure gameplay maths, shared by server (authoritative) and client (display).
local Config = require("../Config")
local Items = require("../Items")
local Skills = require("../Skills")
local Quests = require("../Quests")
local Types = require("../Types")

local Rules = {}

function Rules.xpForLevel(level: number): number
	return math.floor(60 * level ^ 1.45)
end

-- Adds xp in place and returns how many levels were gained.
function Rules.addXp(profile: Types.Profile, amount: number): number
	profile.xp += math.max(0, math.floor(amount))
	local gained = 0
	while profile.level < 40 and profile.xp >= Rules.xpForLevel(profile.level) do
		profile.xp -= Rules.xpForLevel(profile.level)
		profile.level += 1
		profile.skillPoints += 1
		gained += 1
	end
	return gained
end

function Rules.skill(profile: Types.Profile, id: string): number
	local def = Skills[id]
	return if def then (profile.skills[id] or 0) * def.per else 0
end

function Rules.maxHealth(profile: Types.Profile): number
	return Config.Vitals.MaxHealth + (profile.level - 1) * 6
end

function Rules.maxStamina(profile: Types.Profile): number
	return Config.Vitals.MaxStamina + Rules.skill(profile, "long_stride")
end

function Rules.damage(profile: Types.Profile, weaponId: string, roll: number): (number, boolean)
	local item = Items[weaponId]
	local base = (item and item.damage or 5)
		* (1 + (profile.level - 1) * 0.04)
		* (1 + Rules.skill(profile, "firm_grip"))
	local crit = roll < Config.Combat.CritChance + Rules.skill(profile, "hairline")
	return math.floor(base * (if crit then Config.Combat.CritMultiplier else 1) + 0.5), crit
end

function Rules.mitigate(profile: Types.Profile, amount: number, blocking: boolean, heat: boolean): number
	local charm = Items[profile.equipped.charm]
	local keep = 1 - (charm and charm.armor or 0) - Rules.skill(profile, "glaze_guard")
	if heat then
		keep = (1 - (charm and charm.heatWard or 0)) * (1 - Rules.skill(profile, "twice_fired"))
	elseif blocking then
		keep *= 1 - Config.Combat.BlockReduction
	end
	return math.max(1, math.floor(amount * math.max(0.15, keep) + 0.5))
end

function Rules.has(profile: Types.Profile, id: string, count: number): boolean
	return (profile.inventory[id] or 0) >= count
end

function Rules.give(profile: Types.Profile, id: string, count: number)
	assert(Items[id], "unknown item " .. id)
	profile.inventory[id] = math.min(9999, (profile.inventory[id] or 0) + count)
end

function Rules.take(profile: Types.Profile, id: string, count: number): boolean
	if count < 1 or not Rules.has(profile, id, count) then
		return false
	end
	local left = profile.inventory[id] - count
	profile.inventory[id] = if left > 0 then left else nil :: any
	if left <= 0 then
		local eq = profile.equipped
		if eq.weapon == id then
			eq.weapon = "rib_knife"
		elseif eq.bow == id then
			eq.bow = "reed_bow"
		elseif eq.charm == id then
			eq.charm = ""
		end
	end
	return true
end

function Rules.canCraft(profile: Types.Profile, recipe: any): boolean
	if profile.level < recipe.level then
		return false
	end
	for id, need in recipe.needs do
		if not Rules.has(profile, id, need) then
			return false
		end
	end
	return true
end

function Rules.canLearn(profile: Types.Profile, id: string): boolean
	local def = Skills[id]
	if not def or profile.skillPoints < 1 or (profile.skills[id] or 0) >= def.max then
		return false
	end
	return def.requires == nil or (profile.skills[def.requires] or 0) > 0
end

function Rules.learn(profile: Types.Profile, id: string): boolean
	if not Rules.canLearn(profile, id) then
		return false
	end
	profile.skillPoints -= 1
	profile.skills[id] = (profile.skills[id] or 0) + 1
	return true
end

function Rules.sellPrice(id: string): number
	local item = Items[id]
	return if item
			and item.price
			and item.kind ~= "quest"
		then math.max(1, math.floor(item.price * 0.4))
		else 0
end

-- Friendly factions sell cheaper; hostile ones charge more.
function Rules.buyPrice(profile: Types.Profile, id: string, faction: string?): number
	local item = Items[id]
	local rep = if faction then profile.reputation[faction] or 0 else 0
	return math.max(1, math.floor((item.price or 1) * (1 - math.clamp(rep, -50, 50) / 250) + 0.5))
end

function Rules.questAvailable(profile: Types.Profile, id: string): boolean
	local quest = Quests[id]
	if not quest or profile.quests[id] or profile.done[id] then
		return false
	end
	for _, need in quest.requires do
		if not profile.done[need] then
			return false
		end
	end
	return true
end

-- Progresses matching active quests. Returns ids whose step advanced.
function Rules.progress(profile: Types.Profile, kind: string, target: string, amount: number): { string }
	local advanced = {}
	for id, state in profile.quests do
		local quest = Quests[id]
		local step = quest and quest.steps[state.step]
		if step and step.kind == kind and step.target == target then
			state.count = math.min(step.amount, state.count + amount)
			if state.count >= step.amount then
				state.step += 1
				state.count = 0
				table.insert(advanced, id)
			end
		end
	end
	return advanced
end

function Rules.questFinished(profile: Types.Profile, id: string): boolean
	local state, quest = profile.quests[id], Quests[id]
	return state ~= nil and quest ~= nil and state.step > #quest.steps
end

return Rules
