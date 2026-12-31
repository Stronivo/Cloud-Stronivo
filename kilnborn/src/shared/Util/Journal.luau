--!strict
-- Quest rules on a plain profile: starting, advancing, handing in, choosing.
-- The server applies them; the client uses `guide` for the tracker.
local Choices = require("../Choices")
local Creatures = require("../Creatures")
local Dialogue = require("../Dialogue")
local Quests = require("../Quests")
local Rules = require("./Rules")
local Settlements = require("../Settlements")
local Types = require("../Types")
local WorldDef = require("../WorldDef")

local Journal = {}
local REP_LIMIT = 100

export type Guide = {
	id: string?,
	title: string,
	text: string,
	count: number,
	amount: number,
	x: number?,
	z: number?,
}

function Journal.step(profile: Types.Profile, id: string): Types.Step?
	local state, quest = profile.quests[id], Quests[id]
	return if state and quest then quest.steps[state.step] else nil
end

-- Things already in the pack, and animals already won over, count at once.
-- Returns the quests that moved on.
function Journal.settle(profile: Types.Profile): { string }
	local moved = {}
	for id, state in profile.quests do
		local before = state.step
		while true do
			local step = Journal.step(profile, id)
			if not step then
				break
			elseif step.kind == "collect" then
				-- what is in the pack is the count: it has to be there to be handed over
				state.count = math.min(step.amount, profile.inventory[step.target] or 0)
			elseif step.kind == "bond" and profile.mounts[step.target] then
				state.count = step.amount
			end
			if state.count < step.amount then
				break
			end
			state.step += 1
			state.count = 0
		end
		if state.step ~= before then
			table.insert(moved, id)
		end
	end
	return moved
end

function Journal.start(profile: Types.Profile, id: string): boolean
	if not Rules.questAvailable(profile, id) then
		return false
	end
	local quest = Quests[id]
	profile.quests[id] = { step = 1, count = 0 }
	for item, count in quest.gives or {} do
		Rules.give(profile, item, count)
	end
	if quest.category == "Main" or not profile.quests[profile.tracked] then
		profile.tracked = id
	end
	Journal.settle(profile)
	return true
end

-- Quests that end in a conversation hand over what was gathered. When some of
-- it was sold or used, the quest steps back to gathering.
function Journal.handOver(profile: Types.Profile, id: string): (boolean, string?)
	local quest, state = Quests[id], profile.quests[id]
	if quest.steps[#quest.steps].kind ~= "talk" then
		return true, nil
	end
	for index, step in quest.steps do
		if step.kind == "collect" and not Rules.has(profile, step.target, step.amount) then
			state.step, state.count = index, profile.inventory[step.target] or 0
			return false, step.target
		end
	end
	for _, step in quest.steps do
		if step.kind == "collect" then
			Rules.take(profile, step.target, step.amount)
		end
	end
	return true, nil
end

local function addRep(profile: Types.Profile, changes: { [string]: number }?)
	for faction, amount in changes or {} do
		profile.reputation[faction] =
			math.clamp((profile.reputation[faction] or 0) + amount, -REP_LIMIT, REP_LIMIT)
	end
end

-- Pays out a finished quest. Returns levels gained.
function Journal.finish(profile: Types.Profile, id: string): number
	assert(Rules.questFinished(profile, id), id .. " is not finished")
	local quest = Quests[id]
	profile.quests[id] = nil
	profile.done[id] = true
	profile.shards += quest.shards
	for item, count in quest.items or {} do
		Rules.give(profile, item, count)
	end
	addRep(profile, quest.rep)
	if profile.tracked == id then
		profile.tracked = ""
	end
	return Rules.addXp(profile, quest.xp)
end

-- The faction that does not trust the player enough yet, if any.
function Journal.missingTrust(profile: Types.Profile, choice: Choices.Choice): string?
	for faction, need in choice.needs or {} do
		if (profile.reputation[faction] or 0) < need then
			return faction
		end
	end
	return nil
end

function Journal.choose(profile: Types.Profile, id: string, choiceId: string): Choices.Choice?
	for _, choice in Choices[id] or {} do
		if choice.id == choiceId and not Journal.missingTrust(profile, choice) then
			profile.choices[id] = choiceId
			addRep(profile, choice.rep)
			return choice
		end
	end
	return nil
end

-- Daily quests come back once per UTC day.
function Journal.newDay(profile: Types.Profile, day: number)
	if profile.dailyDay ~= day then
		profile.dailyDay = day
		for id, quest in Quests do
			if quest.category == "Daily" then
				profile.done[id] = nil :: any
			end
		end
	end
end

-- Available quests of one giver, the main story first.
function Journal.offers(profile: Types.Profile, npc: string): { string }
	local list = {}
	for id, quest in Quests do
		if quest.giver == npc and Rules.questAvailable(profile, id) then
			table.insert(list, id)
		end
	end
	table.sort(list, function(a, b)
		local mainA, mainB = Quests[a].category == "Main", Quests[b].category == "Main"
		return if mainA ~= mainB then mainA else a < b
	end)
	return list
end

-- Active quests waiting for a word with this person.
function Journal.waiting(profile: Types.Profile, npc: string): { string }
	local list = {}
	for id in profile.quests do
		local step = Journal.step(profile, id)
		if step and step.kind == "talk" and step.target == npc then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return list
end

local function place(kind: string, target: string): (number?, number?)
	if kind == "talk" then
		local npc = Dialogue[target]
		local site = WorldDef.site(npc.site)
		return site.x + npc.offset[1], site.z + npc.offset[2]
	elseif kind == "listen" then
		local x, z = 0, 0
		for _, shell in WorldDef.Trail.shells do
			x += shell[1] / #WorldDef.Trail.shells
			z += shell[2] / #WorldDef.Trail.shells
		end
		return x, z
	elseif kind == "race" then
		local ring = WorldDef.Course.rings[1]
		return ring[1], ring[3]
	elseif kind == "visit" then
		local site = WorldDef.site(target)
		return site.x, site.z
	elseif kind == "kill" or kind == "bond" then
		local def = Creatures[target]
		if def.at then
			return def.at[1][1], def.at[1][2]
		end
		for _, region in WorldDef.Regions do
			if region.id == def.region then
				return region.x, region.z
			end
		end
	elseif kind == "collect" then
		for _, find in Settlements.Finds do
			if find.quest and find.item == target then
				local site = WorldDef.site(find.site)
				return site.x + find.at[1], site.z + find.at[2]
			end
		end
	end
	return nil, nil
end

-- What the tracker shows: the chosen quest, or who to see next in the story.
function Journal.guide(profile: Types.Profile): Guide?
	local pick = if profile.quests[profile.tracked] then profile.tracked else nil
	if not pick then
		local ids = {}
		for id in profile.quests do
			table.insert(ids, id)
		end
		table.sort(ids)
		for _, id in ids do
			if not pick or (Quests[id].category == "Main" and Quests[pick].category ~= "Main") then
				pick = id
			end
		end
	end
	local story: string? = nil
	for id, quest in Quests do
		if quest.category == "Main" and Rules.questAvailable(profile, id) then
			story = id
		end
	end
	if story and (not pick or (Quests[pick].category ~= "Main" and pick ~= profile.tracked)) then
		local giver = Quests[story].giver
		local x, z = place("talk", giver)
		return {
			id = nil,
			title = Quests[story].title,
			text = "Speak with " .. Dialogue[giver].name,
			count = 0,
			amount = 1,
			x = x,
			z = z,
		}
	end
	local step = pick and Journal.step(profile, pick)
	if not pick or not step then
		return nil
	end
	local x, z = place(step.kind, step.target)
	if step.kind == "escort" then
		local fire = WorldDef.Trail.fires[profile.quests[pick].count + 1]
		x, z = fire[1], fire[2]
	end
	return {
		id = pick,
		title = Quests[pick].title,
		text = step.text,
		count = profile.quests[pick].count,
		amount = step.amount,
		x = x,
		z = z,
	}
end

return Journal
