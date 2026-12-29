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
-- saved profiles: defaults, repair and the session lock
local Data, Looks = require("../src/shared/Util/ProfileData"), require("../src/shared/Looks")
local first, why = Data.claim(nil, "A", 1000, 180)
check(first and why == "ok" and first.lock.job == "A", "new player claims a profile")
local held, reason = Data.claim(first, "B", 1100, 180)
check(held == nil and reason == "locked", "second server is refused while the lock is fresh")
check(Data.claim(first, "B", 1181, 180) ~= nil, "a stale lock can be taken over")
check(Data.claim(first, "A", 1001, 180) ~= nil, "the owner can claim again")
local stolen = Data.claim(first, "B", 1181, 180)
check(Data.commit(stolen, first.data, "A", 1200, false) == nil, "the old owner cannot overwrite")
local released = Data.commit(first, first.data, "A", 1200, true)
check(released and released.lock == nil, "release clears the lock")
check(Data.commit(released, first.data, "A", 1201, false) == nil, "a late autosave cannot undo a release")
check(Data.claim(released, "B", 1201, 180) ~= nil, "a released profile opens anywhere")
local _, bad = Data.claim({ data = "junk" }, "A", 1, 180)
check(bad == "unreadable", "broken data is never replaced by a new profile")
local _, newer = Data.claim({ data = { version = 99 } }, "A", 1, 180)
check(newer == "unreadable", "data from a newer game version is left alone")
local odd = Data.new()
odd.inventory.no_such_item, odd.inventory.reed, odd.equipped.weapon, odd.look.glaze =
	4, 7, "slag_maul", "neon"
odd.skills = nil
local fixed = Data.repair(odd)
check(fixed.inventory.no_such_item == nil and fixed.inventory.reed == 7, "unknown items drop, known stay")
check(fixed.equipped.weapon == "rib_knife" and fixed.look.glaze == "celadon", "bad equipment and look reset")
check(type(fixed.skills) == "table" and odd.skills == nil, "repair fills gaps on a copy")
check(not Data.validLook({ glaze = "celadon" }) and not Data.validLook(5), "partial looks are refused")

-- every look builds, and every settlement prop exists
local Figure, Settlements = require("../src/shared/Figure"), require("../src/shared/Settlements")
local shapes = { Ball = true, Block = true, Cylinder = true, Wedge = true }
for mask in Looks.mask do
	for crest in Looks.crest do
		local look = { glaze = "ivory", seam = "ember", mask = mask, crest = crest, shawl = "tide" }
		check(Data.validLook(look), `look {mask}/{crest}`)
		for _, piece in Figure.pieces(Figure.style(look)) do
			if not (shapes[piece.shape] and piece.color and piece.limb) then
				check(false, `figure {mask}/{crest} {piece.name}`)
			end
		end
	end
end
for id, entries in Settlements.Sites do
	check(sites[id], "settlement " .. id)
	for _, e in entries do
		check(Models.Props[e.prop] and (e.at or e.ring), `{id} prop {e.prop}`)
	end
end
for _, s in Settlements.Scatter do
	check(Models.Props[s.prop], "scatter " .. s.prop)
end
for id, item in Items do
	if item.kind == "weapon" or item.kind == "bow" then
		check(require("../src/shared/Arms")[id], "no held shape for " .. id)
	end
end
-- riding
local Riding, Beasts = require("../src/shared/Util/Riding"), require("../src/shared/Creatures")
for kind, def in Beasts do
	if def.mount then
		check(Items[def.treat] and Items[def.treat].kind == "creature", kind .. " has a real treat")
		check(def.mount.fly == 0 or def.mount.swim == 0, kind .. " flies or swims, not both")
		local above, high = Riding.perch(kind)
		check(high > above and above > 1, kind .. " perch")
		for _, mode in { "ground", "air", "water" } do
			local easy, fast = Riding.speed(kind, mode, false, 0), Riding.speed(kind, mode, true, 0)
			check(easy <= fast and Riding.speed(kind, mode, true, 0.21) >= fast, `{kind} {mode} speeds`)
		end
	end
end
check(Riding.speed("kilnram", "ground", true, 0) == 40, "kilnram gallops at 40")
check(Riding.treatsNeeded(0) == 3 and Riding.treatsNeeded(1) == 2 and Riding.treatsNeeded(9) == 1, "treats")
check(Riding.effort("air", false, false, 0) < 0 and Riding.effort("ground", true, false, 0) > 0, "effort")
check(Riding.effort("air", true, true, 0.5) == Riding.effort("air", true, true, 0) / 2, "deep lungs")

print(`{checks - fails}/{checks} passed; campaign-only level {p.level}`)
if fails > 0 then
	error("tests failed")
end
