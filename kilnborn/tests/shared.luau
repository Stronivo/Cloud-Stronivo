-- Run: lune run tests/shared
local Items, Recipes, Quests =
	require("../src/shared/Items"), require("../src/shared/Recipes"), require("../src/shared/Quests")
local Creatures, Models, Dialogue =
	require("../src/shared/Creatures"), require("../src/shared/Models"), require("../src/shared/Dialogue")
local Choices, World, Rules =
	require("../src/shared/Choices"), require("../src/shared/WorldDef"), require("../src/shared/Util/Rules")
local fails, checks = 0, 0
local function check(ok, msg)
	checks += 1
	if not ok then
		fails += 1
		print("FAIL " .. msg)
	end
end
local sites = {}
for _, s in World.Sites do
	sites[s.id] = true
	check(
		math.abs(World.heightAt(s.x, s.z) - s.h) < 8,
		`site {s.id}: ground {World.heightAt(s.x, s.z)} vs {s.h}`
	)
	check(not World.isLava(s.x, s.z), "lava on site " .. s.id)
	check(World.regionAt(s.x, s.z) == s.region, `site {s.id} sits in {World.regionAt(s.x, s.z)}`)
end
for _, r in Recipes do
	check(Items[r.out], "recipe output " .. r.out)
	for id in r.needs do
		check(Items[id], "recipe needs " .. id)
	end
end
for id, c in Creatures do
	check(Models.Creatures[id], "no model for " .. id)
	for d in c.drops do
		check(Items[d], id .. " drops " .. d)
	end
	if c.treat then
		check(Items[c.treat], id .. " treat")
	end
end
for id, q in Quests do
	check(Dialogue[q.giver], id .. " giver")
	check(Dialogue[q.giver].offers[id], id .. " has no offer lines")
	for _, n in q.requires do
		check(Quests[n], id .. " requires " .. n)
	end
	for i in q.items or {} do
		check(Items[i], id .. " rewards " .. i)
	end
	for _, s in q.steps do
		local pool = ({
			talk = Dialogue,
			kill = Creatures,
			bond = Creatures,
			visit = sites,
			collect = Items,
			craft = Items,
		})[s.kind]
		check(pool and pool[s.target], `{id}: {s.kind} {s.target}`)
	end
end
for id, n in Dialogue do
	check(sites[n.site], id .. " site")
	for _, i in n.shop or {} do
		check(Items[i] and Items[i].price, `{id} sells unpriced {i}`)
	end
end
for id in Choices do
	check(Quests[id], "choice " .. id)
end
-- whole campaign is reachable, in order
local p = {
	level = 1,
	xp = 0,
	skillPoints = 0,
	skills = {},
	inventory = {},
	equipped = { weapon = "rib_knife", bow = "", charm = "" },
	quests = {},
	done = {},
	reputation = {},
}
for _ = 1, 40 do
	for id, q in Quests do
		if Rules.questAvailable(p, id) then
			p.quests[id] = { step = 1, count = 0 }
			for _, s in q.steps do
				Rules.progress(p, s.kind, s.target, s.amount)
			end
			if Rules.questFinished(p, id) then
				p.quests[id] = nil
				p.done[id] = true
				Rules.addXp(p, q.xp)
			end
		end
	end
end
for id in Quests do
	check(p.done[id], "unreachable quest " .. id)
end
Rules.give(p, "reed", 5)
check(not Rules.take(p, "reed", 6) and Rules.take(p, "reed", 5) and p.inventory.reed == nil, "inventory take")
print(`{checks - fails}/{checks} passed; campaign-only level {p.level}`)
if fails > 0 then
	error("tests failed")
end
