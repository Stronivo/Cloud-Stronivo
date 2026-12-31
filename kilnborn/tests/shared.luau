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
			race = { line = true },
			listen = { nib = true },
			escort = { nib = true },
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
check(fixed.equipped.weapon == "rib_knife" and fixed.look.glaze == "cobalt", "bad equipment and look reset")
check(type(fixed.skills) == "table" and odd.skills == nil, "repair fills gaps on a copy")
check(not Data.validLook({ glaze = "celadon" }) and not Data.validLook(5), "partial looks are refused")

local old = Data.new()
old.settings = { music = 0.2, sfx = 5 }
local mended = Data.repair(old)
check(
	mended.settings.music == 0.2 and mended.settings.detail == "auto" and mended.settings.shake == true,
	"new settings join old saves"
)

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
-- landscape beyond the height field
for i, b in World.Bridges do
	for _, tip in { b.from, b.to } do
		check(World.heightAt(tip[1], tip[2]) > 1, `bridge {i} ends on land`)
		check(World.lavaDistance(tip[1], tip[2]) > 14, `bridge {i} ends clear of lava`)
	end
end
for i, b in World.Bridges do
	local ya, yb = World.heightAt(b.from[1], b.from[2]) + 0.3, World.heightAt(b.to[1], b.to[2]) + 0.3
	local worst = -math.huge
	for k = 0, 1, 0.02 do
		local x, z = b.from[1] + (b.to[1] - b.from[1]) * k, b.from[2] + (b.to[2] - b.from[2]) * k
		worst = math.max(worst, World.heightAt(x, z) - (ya + (yb - ya) * k - b.sag * 4 * k * (1 - k)))
	end
	check(worst < 1, `bridge {i} deck stays above the ground ({worst})`)
end
for i, d in World.Decks do
	check(World.heightAt(d[1], d[2]) < 1, `raft {i} stands in water`)
end
for i, l in World.DeckLinks do
	check(
		World.Decks[l.deck] and World.heightAt(l.shore[1], l.shore[2]) > 1,
		`raft link {i} reaches the shore`
	)
end
for i, isle in World.Isles do
	local top, under = World.isleAt(isle, isle.x, isle.z)
	check(top and under and top - under > 20, `isle {i} has rock under it`)
	for a = 0, 330, 30 do
		for _, share in { 0, 0.5, 0.9 } do
			local x = isle.x + math.cos(math.rad(a)) * isle.r * share
			local z = isle.z + math.sin(math.rad(a)) * isle.r * share
			local _, low = World.isleAt(isle, x, z)
			check(not low or low > World.heightAt(x, z) + 6, `isle {i} floats clear of the ground`)
		end
	end
end
for i, islet in World.Islets do
	check(World.heightAt(islet[1], islet[2]) > 12, `islet {i} stands above the sea`)
end

-- quests as the server runs them, start to finish
local Journal = require("../src/shared/Util/Journal")
local sources = { reed = true }
for _, y in Settlements.Yields do
	if y.item then
		sources[y.item] = true
	end
	for region, item in y.by or {} do
		sources[item] = true
		check(Items[item], `{region} pot holds {item}`)
	end
end
for _, c in Creatures do
	for id in c.drops do
		sources[id] = true
	end
end
for _, n in Dialogue do
	for _, id in n.shop or {} do
		sources[id] = true
	end
end
for _, q in Quests do
	for _, pack in { q.gives or {}, q.items or {} } do
		for id in pack do
			sources[id] = true
		end
	end
end
for id, find in Settlements.Finds do
	sources[find.item] = true
	local site = World.site(find.site)
	local x, z = site.x + find.at[1], site.z + find.at[2]
	check(Models.Props[find.prop] and Items[find.item], id .. " has a shape")
	check(World.lavaDistance(x, z) > 14, id .. " is clear of lava")
	check(
		(World.heightAt(x, z) > 1) == (find.site ~= "sunkenkiln"),
		id .. " lies on the right side of the water"
	)
end
for _, r in Recipes do
	sources[r.out] = true
end
for id in Data.new().inventory do
	sources[id] = true
end
for id in Items do
	check(sources[id], "no way to get " .. id)
end

local hero = Data.new()
local order = {}
local function finish(id)
	while not Rules.questFinished(hero, id) do
		local step = Journal.step(hero, id)
		local last = hero.quests[id].step == #Quests[id].steps
		if step.kind == "talk" and last and not Choices[id] then
			local ok, short = Journal.handOver(hero, id)
			check(ok, `{id} is short on {short}`)
			hero.quests[id].step += 1
		else
			if step.kind == "collect" then
				Rules.give(hero, step.target, 1)
			elseif step.kind == "bond" then
				hero.mounts[step.target] = 1
			end
			Rules.progress(hero, step.kind, step.target, 1)
			Journal.settle(hero)
		end
	end
	Journal.finish(hero, id)
	table.insert(order, id)
end
Journal.newDay(hero, 1)
for _ = 1, 30 do
	for id in Quests do
		if Rules.questAvailable(hero, id) and Quests[id].category ~= "Daily" then
			check(Journal.start(hero, id), id .. " starts")
			if Choices[id] then
				while Journal.step(hero, id).kind ~= "talk" do
					local step = Journal.step(hero, id)
					Rules.progress(hero, step.kind, step.target, step.amount)
				end
				local pick = if id == "c3_side" then "ask" else "share"
				check(Journal.choose(hero, id, "nothing") == nil, id .. " refuses a made-up answer")
				check(Journal.choose(hero, id, pick), `{id}: {pick} can be chosen after every side quest`)
			end
			finish(id)
		end
	end
end
check(#order == 18, `campaign and side quests finish, {#order}`)
check(
	hero.inventory.bell_tongue == nil and hero.inventory.maker_mark == nil,
	"handed-in things leave the pack"
)
check(Journal.guide(hero) == nil, "nothing left to point at")
local fresh = Data.new()
check(Journal.guide(fresh).text == "Speak with Pell", "a new player is sent to Pell")
Journal.start(fresh, "c1_wake")
check(fresh.tracked == "c1_wake" and Journal.waiting(fresh, "pell")[1] == "c1_wake", "Pell is waiting")
check(not Journal.start(fresh, "c1_wake") and not Journal.start(fresh, "c5_door"), "no early or double start")
fresh.done.c1_wake, fresh.quests.c1_wake = true, nil
Journal.start(fresh, "d_gather")
Rules.give(fresh, "reed", 8)
Journal.settle(fresh)
Rules.take(fresh, "reed", 5)
local handed, lacking = Journal.handOver(fresh, "d_gather")
check(not handed and lacking == "reed" and fresh.quests.d_gather.step == 1, "sold reeds must be found again")
Rules.give(fresh, "reed", 5)
Journal.settle(fresh)
check(Journal.handOver(fresh, "d_gather") and fresh.inventory.reed == nil, "the basket is handed over")
fresh.quests.d_gather.step = 3
Journal.finish(fresh, "d_gather")
check(not Rules.questAvailable(fresh, "d_gather"), "a daily is done for the day")
Journal.newDay(fresh, 2)
check(Rules.questAvailable(fresh, "d_gather"), "and returns the next day")
check(
	not Settlements.canFind(fresh, "letter") and Settlements.canFind(fresh, "mark_bed"),
	"finds appear when they should"
)

-- loot from the last kill counts once, although the kill itself moves the quest on
local hunter = Data.new()
for _, id in { "c1_wake", "c1_burrs", "c1_letter", "n_small", "c2_march" } do
	hunter.done[id] = true
end
Journal.start(hunter, "c2_geese")
Rules.progress(hunter, "kill", "flintgoose", 5)
Rules.give(hunter, "clinker", 7)
Journal.settle(hunter)
Journal.settle(hunter)
check(hunter.quests.c2_geese.step == 2 and hunter.quests.c2_geese.count == 7, "seven clinkers are seven")
Rules.give(hunter, "clinker", 1)
Journal.settle(hunter)
check(hunter.quests.c2_geese.step == 3 and Journal.handOver(hunter, "c2_geese"), "the eighth finishes it")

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

-- flight: a dive gives speed, a climb takes it, and the course is flyable
local store = 0
for _ = 1, 40 do
	store = Riding.momentum(store, -0.8, 0.1)
end
check(store == 1 and Riding.airSpeed(60, 1) == 60 * 1.35, "a long dive fills the store")
local level = Riding.momentum(store, 0, 1)
check(level < 1 and level > 0.7, "level flight leaks slowly")
check(Riding.momentum(store, 0.8, 1) < level, "a climb spends it faster")
check(Riding.momentum(0, 0.5, 1) == 0, "never below nothing")
check(Riding.turnRate(20) > Riding.turnRate(80), "fast means wide turns")
check(
	Riding.effort("air", true, true, 0, "lift") > 0 and Riding.effort("air", true, true, 0, "dive") > 0,
	"free air"
)
check(Riding.effort("ground", true, true, 0, "dive") < 0, "but not on the ground")
check(Riding.callWait(2) < Riding.callWait(1) and Riding.stamina("vellwing", 3) == 120, "gifts of trust")
for i, draft in World.Drafts do
	local ground = World.heightAt(draft.x, draft.z)
	check(draft.top > math.max(ground, 0) + 60, `draft {i} rises above the ground`)
	check(World.draftAt(draft.x, ground + 5, draft.z) == 1, `draft {i} lifts in the middle`)
	check(World.draftAt(draft.x, draft.top + 1, draft.z) == 0, `draft {i} ends at its top`)
end
local rings = World.Course.rings
for i, ring in rings do
	check(ring[2] - World.heightAt(ring[1], ring[3]) > 17, `ring {i} hangs clear`)
	local before = rings[i - 1]
	if before then
		for t = 0, 1, 0.05 do
			local x, z = before[1] + (ring[1] - before[1]) * t, before[3] + (ring[3] - before[3]) * t
			check(
				before[2] + (ring[2] - before[2]) * t - World.heightAt(x, z) > 9,
				`the way to ring {i} is open`
			)
		end
	end
end
for i, medal in World.Course.medals do
	check(i == 1 or medal.time > World.Course.medals[i - 1].time, "medals go from fast to slow")
end

-- the walk home: hurrying is enough, dawdling is not, and arms help
local Warmth, C2 = require("../src/shared/Util/Warmth"), require("../src/shared/Config").Company
local function leg(from, gap, how, wait, dry)
	local warmth, left, time = from, gap, 0
	while left > 0 or wait > 0 do
		warmth = Warmth.step(warmth, { fire = left, owner = 5, carried = how == "carry", dry = dry }, 0.1)
		if left > 0 then
			left -= (if how == "carry" then C2.CarryPace else Warmth.speed(warmth)) * 0.1
		else
			wait -= 0.1
		end
		time += 0.1
		if warmth <= 0 then
			return 0, time
		end
	end
	return warmth, time
end
local fires, longest = World.Trail.fires, 0
for i = 2, #fires do
	local gap = math.sqrt((fires[i][1] - fires[i - 1][1]) ^ 2 + (fires[i][2] - fires[i - 1][2]) ^ 2)
	longest = math.max(longest, gap)
	local walked, carried = leg(100, gap - C2.FireReach, "walk", 0), leg(100, gap - C2.FireReach, "carry", 0)
	check(walked > 25, `a warm child can walk to fire {i}, {walked} left`)
	check(carried > walked, `and arrives warmer in somebody's arms, {carried}`)
	check(World.heightAt(fires[i][1], fires[i][2]) > 3, `fire {i} is dry`)
end
check(leg(100, longest * 2.2, "walk", 0) == 0, "wandering about is too much rain")
check(leg(C2.Revived, longest - C2.FireReach, "carry", 0) > 0, "nobody gets stuck: carrying always works")
for _, i in World.Trail.crying do
	local shell = World.Trail.shells[i]
	check(World.heightAt(shell[1], shell[2]) > 3, `shell {i} is dry`)
	local gap = math.sqrt((shell[1] - fires[1][1]) ^ 2 + (shell[2] - fires[1][2]) ^ 2)
	check(leg(100, gap - C2.FireReach, "walk", 0, true) > 25, `one can walk to the first fire from shell {i}`)
	check(leg(C2.Revived, gap - C2.FireReach, "carry", 0, true) > 0, `or be carried from shell {i}`)
end
local Evenings = require("../src/shared/Evenings")
local heard = {}
for _, evening in Evenings do
	check(Quests[evening.after] and not heard[evening.id], "evening " .. evening.id)
	heard[evening.id] = true
	for _, line in evening.lines do
		check(line.who == "Pell" or line.who == "Nib", "only those at home talk by the fire")
	end
end

-- bonds grow, never shrink, and stop at the top
local lastBond = 0
for trust = 0, 1200 do
	local level, share = Riding.bond(trust)
	check(level >= lastBond and level <= Riding.TopBond and share >= 0 and share <= 1, `bond at {trust}`)
	lastBond = level
end
check(lastBond == Riding.TopBond and #Riding.Gifts == Riding.TopBond, "every bond level has its gift")
check(Riding.bond(1) == 1, "a new friend starts at the first level")

-- skills: only in order, only with points, never past the top
local Skills = require("../src/shared/Skills")
local pupil = Data.new()
check(not Rules.learn(pupil, "long_stride"), "no point, no skill")
pupil.skillPoints = 100
check(not Rules.learn(pupil, "light_foot"), "a skill needs the one it grows from")
for _ = 1, 40 do
	for id in Skills do
		Rules.learn(pupil, id)
	end
end
local spent = 0
for id, skill in Skills do
	check(pupil.skills[id] == skill.max, id .. " can be mastered")
	check(skill.requires == nil or Skills[skill.requires], id .. " grows from a real skill")
	spent += skill.max
end
check(pupil.skillPoints == 100 - spent, "every rank costs one point")

-- the field book: knowing an animal takes different sights, not repeated ones
local Fieldbook, Lore = require("../src/shared/Util/Fieldbook"), require("../src/shared/Lore")
for kind in Creatures do
	check(Lore[kind] and #Lore[kind].known > 10 and #Lore[kind].understood > 10, kind .. " has its page")
end
local reader = Data.new()
check(Fieldbook.rank(reader, "burrhog") == 0, "unknown at first")
check(Fieldbook.note(reader, "burrhog", "rest") and not Fieldbook.note(reader, "burrhog", "rest"), "once")
check(Fieldbook.rank(reader, "burrhog") == 1, "seen")
Fieldbook.note(reader, "burrhog", "hunt")
Fieldbook.note(reader, "burrhog", "fall")
check(Fieldbook.rank(reader, "burrhog") == 3, "understood")
check(
	not Fieldbook.note(reader, "dragon", "rest") and not Fieldbook.note(reader, "burrhog", "sing"),
	"made up"
)
Fieldbook.note(reader, "vellwing", "bond")
check(Fieldbook.rank(reader, "vellwing") == 3, "a friend is understood")
check(Fieldbook.sight("dead", false) == nil and Fieldbook.sight("idle", true) == "night", "sights")

-- the waiting squares: up to four leave together, after thirty seconds or when full
local Waiting, Lobby = require("../src/shared/Util/Waiting"), require("../src/shared/LobbyDef")
local L = require("../src/shared/Config").Lobby
local square = Waiting.new()
check(Waiting.step(square, {}, 0) == nil and square.ends == nil, "an empty square waits for nobody")
check(
	Waiting.step(square, { "a" }, 10) == nil and square.ends == 10 + L.Wait,
	"the first one starts the clock"
)
check(Waiting.step(square, { "a", "b" }, 25) == nil and square.ends == 40, "a second one does not move it")
check(Waiting.step(square, { "b" }, 30) == nil and #square.members == 1, "whoever steps out is out")
local gone = Waiting.step(square, { "b" }, 40)
check(gone and #gone == 1 and gone[1] == "b", "one alone may leave when the time is up")
check(#square.members == 0 and square.ends == nil, "and the square is free again")
Waiting.step(square, { "a", "b", "c" }, 100)
check(
	Waiting.step(square, { "a", "b", "c", "d", "e" }, 101) == nil and #square.members == 4,
	"a fifth has no seat"
)
check(square.full and square.ends == 101 + L.FullWait, "a full square hurries")
check(
	Waiting.step(square, { "a", "b", "c" }, 102) == nil and square.ends == 102 + L.Wait,
	"or waits for a new fourth"
)
Waiting.step(square, { "a", "b", "c", "d" }, 103)
gone = Waiting.step(square, { "a", "b", "c", "d", "e" }, 103 + L.FullWait)
check(gone and #gone == 4 and not table.find(gone, "e"), "four leave together")
Waiting.step(square, { "a" }, 200)
Waiting.step(square, {}, 205)
check(square.ends == nil, "an abandoned square stops its clock")
Waiting.step(square, { "a", "b" }, 300)
Waiting.step(square, { "a", "b", "c", "d" }, 329)
check(square.ends == 330, "filling up never makes anyone wait longer")
check(#Lobby.Squares == 4 and L.Seats == 4 and L.Wait == 30, "four squares, four seats, thirty seconds")
for i, spot in Lobby.Squares do
	check(Lobby.inside(spot, spot.x, spot.z), `square {i} holds its middle`)
	local reach = math.sqrt((spot.x - Lobby.Centre[1]) ^ 2 + (spot.z - Lobby.Centre[3]) ^ 2)
	check(reach + L.Side * 0.72 < Lobby.Paving, `square {i} lies on the paving`)
	for k = i + 1, #Lobby.Squares do
		local other = Lobby.Squares[k]
		local gap = math.sqrt((spot.x - other.x) ^ 2 + (spot.z - other.z) ^ 2)
		check(gap > L.Side * 1.42, `squares {i} and {k} do not touch`)
	end
	for n = 1, 40 do
		local x, _, z = Lobby.arrival(n)
		check(not Lobby.inside(spot, x, z), `nobody arrives inside square {i}`)
	end
end
do
	local top = World.isleAt(Lobby.Isles[1], Lobby.Centre[1] + 40, Lobby.Centre[3])
	check(top and math.abs(top - Lobby.Isles[1].y) < 0.01 and top < Lobby.Floor - 2, "the yard is level")
end

-- meshes: every packed model opens, and creatures keep all the pieces the game moves
local fs, serde = require("@lune/fs"), require("@lune/serde")
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local VALUE = {}
for i = 1, 64 do
	VALUE[string.byte(ALPHABET, i)] = i - 1
end
local function base64(text)
	local out, size = buffer.create(#text // 4 * 3), 0
	for i = 1, #text, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local n = VALUE[a] * 262144 + VALUE[b] * 4096 + (VALUE[c] or 0) * 64 + (VALUE[d] or 0)
		buffer.writeu8(out, size, n // 65536)
		buffer.writeu8(out, size + 1, n // 256 % 256)
		buffer.writeu8(out, size + 2, n % 256)
		size += if d ~= 61 then 3 elseif c ~= 61 then 2 else 1
	end
	return buffer.readstring(out, 0, size)
end
local function piecesOf(name, folder)
	folder = folder or "meshes"
	local packed, i = require(`../src/{folder}/{name}`), 2
	while fs.isFile(`src/{folder}/{name}.{i}.luau`) do
		packed ..= require(`../src/{folder}/{name}.{i}`)
		i += 1
	end
	local b = buffer.fromstring(serde.decompress("zstd", base64(packed)))
	local at, pieces, sizes, total = 1, {}, {}, 0
	local function text()
		local length = buffer.readu8(b, at)
		at += 1 + length
		return buffer.readstring(b, at - length, length)
	end
	for _ = 1, buffer.readu8(b, 0) do
		local piece, _, rides, skin = text(), text(), text(), text()
		check(skin == "" or fs.isFile(`src/textures/{skin}.luau`), `{name}.{piece} wears {skin}`)
		local places = bit32.btest(buffer.readu8(b, at), 8)
		at += 3 + (if bit32.btest(buffer.readu8(b, at), 4) then 19 else 0)
		local box = {}
		for k = 0, 5 do
			box[k + 1] = string.format("%.2f", buffer.readf32(b, at + k * 4))
		end
		at += 24
		local vertices, faces = buffer.readu16(b, at), buffer.readu16(b, at + 2)
		local colors, normals = buffer.readu16(b, at + 4), buffer.readu16(b, at + 6)
		check(faces > 0 and faces <= 20000, `{name}.{piece} has {faces} triangles`)
		at += 8 + vertices * 10 + (colors + normals) * 3 + faces * 6 + (if places
			then 16 + vertices * 4
			else 0)
		pieces[piece] = rides
		total += faces
		sizes[piece] = table.concat(box, " ")
	end
	check(at == buffer.len(b), name .. " mesh data has the right length")
	return pieces, sizes, total
end
-- drawn as part of a neighbour that moves the same way
local MERGED = { Beak = true, EyeL = true, EyeR = true }
for _, file in fs.readDir("src/meshes") do
	local name = string.match(file, "^([^.]+)%.luau$")
	if name then
		local pieces, sizes, total = piecesOf(name)
		-- the light twin has the same pieces in the same boxes, and far less in them
		local few, fewSizes, less = piecesOf(name, "lite")
		for piece in pieces do
			check(few[piece], `the light {name} has no {piece}`)
			check(fewSizes[piece] == sizes[piece], `the light {name}.{piece} has another size`)
		end
		check(
			less <= total and (total < 800 or less < total * 0.55),
			`the light {name} is not light: {less} of {total}`
		)
		local creature = Models.Creatures[name]
		check(
			creature
				or name == "figure"
				or name == "nib"
				or name == "arms"
				or Models.Props[string.gsub(name, "_%d+$", "")],
			"mesh without a model: " .. name
		)
		if creature then
			local specs = {}
			for _, spec in creature.parts do
				specs[spec.name] = true
				check(
					not spec.anim or pieces[spec.name] or MERGED[spec.name],
					`{name} has no {spec.name} to move`
				)
			end
			for piece, rides in pieces do
				check(rides == "" or specs[rides], `{name}.{piece} rides on {rides}`)
			end
		end
	end
end
for kind in Models.Creatures do
	check(fs.isFile(`src/meshes/{kind}.luau`), "no mesh for " .. kind)
end

-- the sky: every hour comes round, weather blends, eruptions stay apart
local Sky, SkyConfig = require("../src/shared/Util/Sky"), require("../src/shared/Config").Sky
check(math.abs(Sky.hour(0) - SkyConfig.FirstHour) < 0.01, "a server starts in the morning")
check(not Sky.isNight(0), "a server starts by day")
for _, seed in { 1, 7319, 99991 } do
	local seen, dark, wetSlots, blasts, before = {}, 0, 0, {}, Sky.weather(0, seed)
	local last = Sky.hour(0)
	for t = 0, 40 * SkyConfig.DayLength, 5 do
		local hour = Sky.hour(t)
		check(hour >= 0 and hour < 24, "hour out of range")
		check((hour - last) % 24 < 0.5, `the clock jumps at {t}`)
		last = hour
		dark += if Sky.isNight(t) then 5 else 0
		local weather, kind = Sky.weather(t, seed)
		seen[kind] = true
		for key, value in weather do
			check(math.abs(value - before[key]) < 0.3, `{key} jumps at {t}`)
		end
		before = weather
		local power, number, since = Sky.eruption(t, seed)
		check(power >= 0 and power <= 1, "eruption power")
		if power > 0 then
			blasts[number] = true
			check(since <= SkyConfig.EruptionLength, "an eruption that does not end")
		end
	end
	for kind in Sky.Kinds do
		check(seen[kind], `seed {seed} never has {kind}`)
	end
	for slot = 1, 400 do
		if Sky.Kinds[Sky.kindAt(slot, seed)].rain > 0 then
			wetSlots += 1
			check(Sky.Kinds[Sky.kindAt(slot + 1, seed)].rain == 0, `rain twice running at {slot}`)
		end
	end
	check(wetSlots > 40 and wetSlots < 180, `{wetSlots} wet stretches of 400`)
	check(math.abs(dark / (40 * SkyConfig.DayLength) - SkyConfig.NightShare) < 0.02, "length of the night")
	local count = 0
	for _ in blasts do
		count += 1
	end
	check(count >= 85 and count <= 92, `{count} eruptions`)
end

print(`{checks - fails}/{checks} passed; campaign-only level {p.level}`)
if fails > 0 then
	error("tests failed")
end
