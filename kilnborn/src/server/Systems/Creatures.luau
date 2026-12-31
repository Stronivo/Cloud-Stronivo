--!strict
-- Every wild creature lives here. The server moves one invisible root part per
-- creature and decides all hits; clients draw the body from the attributes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Defs = require(Shared.Creatures)
local Items = require(Shared.Items)
local Models = require(Shared.Models)
local Rules = require(Shared.Util.Rules)
local WorldDef = require(Shared.WorldDef)
local Journey = require(script.Parent.Journey)
local Net = require(script.Parent.Net)
local Profiles = require(script.Parent.Profiles)
local Skies = require(script.Parent.Skies)
local Vitals = require(script.Parent.Vitals)
local World = require(script.Parent.World)

export type Beast = {
	kind: string,
	def: Defs.Creature,
	root: Part,
	pos: Vector3,
	face: Vector3,
	home: Vector3,
	hp: number,
	state: string,
	target: Player?,
	goal: Vector3?,
	untilTime: number,
	nextAttack: number,
	busyUntil: number,
	hurtBy: { [Player]: number },
	blows: { [Player]: number }, -- when each of them last struck
	summoned: boolean,
	minion: boolean,
	move: number,
}

local Creatures = {}
local TICK, AWAKE = 0.1, 340
local CURIOUS = 46
local RESPAWN, BOSS_RESPAWN, WINDUP = 45, 300, 0.45
local YIELD = 240 -- how long a beaten boss sits where it stopped
local SHARE = 130 -- how close friends must be to count
local PATIENCE = 10 -- seconds without a blow before a patient one lets you be
local MINION = { slagmatron = "clinkercrab", warden = "unfired" }
local beasts: { [Beast]: boolean } = {}
local byRoot: { [Instance]: Beast } = {}
local folder: Folder
local random = Random.new()
local killed: { (Player, string) -> () } = {}
local spawned: { (Beast) -> () } = {}

-- Mounts answers this: is the player holding something this creature wants?
Creatures.curious = nil :: ((Player, string) -> boolean)?

function Creatures.onSpawn(listener: (Beast) -> ())
	table.insert(spawned, listener)
end

function Creatures.onKilled(listener: (Player, string) -> ())
	table.insert(killed, listener)
end

function Creatures.byRoot(root: Instance): Beast?
	return byRoot[root]
end

function Creatures.all(): { [Beast]: boolean }
	return beasts
end

local function restHeight(def: Defs.Creature, kind: string, x: number, z: number): number
	local floor = WorldDef.heightAt(x, z)
	if def.realm == "water" then
		return math.clamp(floor + 6, -40, -3)
	elseif def.realm == "air" then
		return math.max(floor, 0) + 16
	end
	return floor + Models.Creatures[kind].ground
end

local function standable(def: Defs.Creature, x: number, z: number): boolean
	local h = WorldDef.heightAt(x, z)
	if def.realm == "water" then
		return h < -9
	elseif def.realm == "air" then
		return math.max(math.abs(x), math.abs(z)) < 900
	end
	return h > 1.5 and WorldDef.lavaDistance(x, z) > 11
end

local function setState(beast: Beast, state: string)
	if beast.state ~= state then
		beast.state = state
		beast.root:SetAttribute("State", state)
	end
end

local function findHome(def: Defs.Creature): Vector3?
	for _ = 1, 60 do
		local cx, cz = 0, 0
		if def.at then
			local spot = def.at[random:NextInteger(1, #def.at)]
			cx, cz = spot[1], spot[2]
		else
			for _, region in WorldDef.Regions do
				if region.id == def.region then
					cx, cz = region.x, region.z
				end
			end
		end
		local a, d = random:NextNumber(0, math.pi * 2), math.sqrt(random:NextNumber()) * def.spread
		local x, z = cx + math.cos(a) * d, cz + math.sin(a) * d
		local slope = math.abs(WorldDef.heightAt(x + 4, z) - WorldDef.heightAt(x - 4, z)) / 8
		local clear = def.at ~= nil or not World.nearSite(x, z, 10)
		if standable(def, x, z) and clear and (def.realm ~= "land" or slope < 0.8) then
			return Vector3.new(x, 0, z)
		end
	end
	return nil
end

local function create(kind: string, home: Vector3, minion: boolean): Beast
	local def = Defs[kind]
	local root = Instance.new("Part")
	root.Name = kind
	root.Anchored, root.CanCollide, root.CanTouch, root.CanQuery = true, false, false, false
	root.Transparency = 1
	root.Size = Vector3.one * 2
	local pos = Vector3.new(home.X, restHeight(def, kind, home.X, home.Z), home.Z)
	local a = random:NextNumber(0, math.pi * 2)
	local face = Vector3.new(math.cos(a), 0, math.sin(a))
	root.CFrame = CFrame.lookAlong(pos, face)
	root:SetAttribute("Kind", kind)
	root:SetAttribute("Hp", def.hp)
	root:SetAttribute("State", "idle")
	root.Parent = folder
	local beast: Beast = {
		kind = kind,
		def = def,
		root = root,
		pos = pos,
		face = face,
		home = pos,
		hp = def.hp,
		state = "idle",
		target = nil,
		goal = nil,
		untilTime = os.clock() + random:NextNumber(1, 5),
		nextAttack = 0,
		busyUntil = 0,
		hurtBy = {},
		blows = {},
		summoned = false,
		minion = minion,
		move = 0,
	}
	beasts[beast], byRoot[root] = true, beast
	for _, listener in spawned do
		listener(beast)
	end
	return beast
end

local function spawnWild(kind: string)
	local def = Defs[kind]
	while def.nocturnal and not Skies.isNight() do
		task.wait(10)
	end
	local home = findHome(def)
	if home then
		create(kind, home, false)
	else
		warn(`[Creatures] no room for {kind}`)
	end
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function remove(beast: Beast, delay: number)
	beasts[beast], byRoot[beast.root] = nil, nil
	setState(beast, if beast.def.yields then "yield" else "dead")
	task.delay(if beast.def.yields then YIELD else delay, function()
		beast.root:Destroy()
	end)
	if beast.kind == "warden" then
		for player in beast.hurtBy do
			Net.fire(
				player,
				"Notify",
				"It sits down. The iron slides off its left hand, and there is a thumbprint in it.",
				"level"
			)
		end
	end
	-- whatever it called for help loses heart
	if beast.def.boss then
		for other in table.clone(beasts) do
			if other.minion and flat(other.pos - beast.pos).Magnitude < 160 then
				remove(other, delay)
			end
		end
	end
	if not beast.minion then
		task.delay(if beast.def.boss then BOSS_RESPAWN else RESPAWN, spawnWild, beast.kind)
	end
end

-- Sends one straight at somebody. It does not come back when it is beaten.
function Creatures.ambush(kind: string, at: Vector3, target: Player)
	local beast = create(kind, at, true)
	beast.target = target
	setState(beast, "chase")
end

-- Takes a tamed creature out of the wild; another one moves in later.
function Creatures.release(beast: Beast)
	if beasts[beast] then
		beasts[beast], byRoot[beast.root] = nil, nil
		beast.root:Destroy()
		task.delay(RESPAWN, spawnWild, beast.kind)
	end
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or not character:GetAttribute("Dressed") then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- An island belongs to one group, so everyone who stood by is paid in full.
local function reward(beast: Beast)
	for _, player in Players:GetPlayers() do
		local profile, share = Profiles.get(player), beast.hurtBy[player] or 0
		local root = rootOf(player)
		local near = root ~= nil and (root.Position - beast.pos).Magnitude < SHARE
		if profile and (near or share >= beast.def.hp * 0.1) then
			local levels = Rules.addXp(profile, beast.def.xp)
			profile.bestiary[beast.kind] = (profile.bestiary[beast.kind] or 0) + 1
			local found, got = {}, {}
			for id, amount in beast.def.drops do
				local count = if amount >= 1 then amount elseif random:NextNumber() < amount then 1 else 0
				if count > 0 then
					Rules.give(profile, id, count)
					table.insert(got, { id, count })
					table.insert(found, `{count} {Items[id].name}`)
				end
			end
			Net.fire(
				player,
				"Notify",
				`+{beast.def.xp} xp` .. (if #found > 0 then "  ·  " .. table.concat(found, ", ") else ""),
				"loot"
			)
			Journey.levels(player, levels)
			Journey.record(player, "kill", beast.kind, 1)
			for _, drop in got do
				Journey.record(player, "collect", drop[1], drop[2])
			end
			for _, listener in killed do
				task.spawn(listener, player, beast.kind)
			end
		end
	end
end

function Creatures.damage(beast: Beast, player: Player, amount: number, crit: boolean)
	if not beasts[beast] then
		return
	end
	local dealt = math.min(beast.hp, amount)
	beast.hp -= dealt
	beast.hurtBy[player] = (beast.hurtBy[player] or 0) + dealt
	beast.blows[player] = os.clock()
	beast.root:SetAttribute("Hp", beast.hp)
	Net.fireAll("Hit", beast.pos + Vector3.new(0, beast.def.radius, 0), amount, crit, false)
	if beast.hp <= 0 then
		remove(beast, 1.6)
		reward(beast)
		return
	end
	if beast.def.damage <= 0 then
		if beast.def.temper == "wary" then
			beast.target, beast.untilTime = player, os.clock() + 6
			setState(beast, "flee")
		end
		return
	end
	-- Being hit wakes the whole pack.
	for other in beasts do
		if
			other == beast
			or (beast.def.pack and other.kind == beast.kind and (other.pos - beast.pos).Magnitude < 70)
		then
			if not other.target then
				other.target = player
				setState(other, "chase")
			end
		end
	end
end

local function sheltered(position: Vector3): boolean
	for _, id in { "coolingbed", "hearthloom", "clinkerrest", "highline", "hullhaven" } do
		local site = WorldDef.site(id)
		if (position.X - site.x) ^ 2 + (position.Z - site.z) ^ 2 < site.r ^ 2 then
			return true
		end
	end
	return false
end

local function reachable(beast: Beast, position: Vector3): boolean
	if sheltered(position) then
		return false
	elseif beast.def.realm == "water" then
		return position.Y < 3 and WorldDef.heightAt(position.X, position.Z) < -6
	end
	return true
end

local function travel(beast: Beast, goal: Vector3, speed: number, dt: number): boolean
	local offset = flat(goal - beast.pos)
	local distance = offset.Magnitude
	if distance < 1 then
		return true
	end
	local direction = offset.Unit
	local step = math.min(distance, speed * dt)
	-- Try straight on, then feel around the obstacle.
	for _, turn in { 0, 0.7, -0.7, 1.4, -1.4 } do
		local way = CFrame.Angles(0, turn, 0):VectorToWorldSpace(direction)
		local probe = beast.pos + way * (step + 3)
		if standable(beast.def, probe.X, probe.Z) then
			local x, z = beast.pos.X + way.X * step, beast.pos.Z + way.Z * step
			local y = restHeight(beast.def, beast.kind, x, z)
			if beast.def.realm ~= "land" then
				if beast.target and beast.state ~= "flee" then
					y = math.max(WorldDef.heightAt(x, z) + 3, goal.Y + 1)
					if beast.def.realm == "water" then
						y = math.min(y, -1.5)
					end
				end
				y = beast.pos.Y + math.clamp(y - beast.pos.Y, -speed * dt, speed * dt)
			end
			beast.pos = Vector3.new(x, y, z)
			beast.face = way
			beast.move = speed
			return false
		end
	end
	return true
end

local function telegraph(at: Vector3, radius: number, seconds: number, damage: number, from: Beast)
	local ground = Vector3.new(at.X, WorldDef.heightAt(at.X, at.Z), at.Z)
	Net.fireAll("Telegraph", ground, radius, seconds)
	task.delay(seconds, function()
		if not beasts[from] then
			return
		end
		setState(from, "attack")
		for _, player in Players:GetPlayers() do
			local root = rootOf(player)
			if
				root
				and flat(root.Position - ground).Magnitude <= radius
				and root.Position.Y - ground.Y < 9
			then
				Vitals.hurt(player, damage, false, ground)
			end
		end
	end)
end

-- Bosses never hit without drawing the danger on the ground first.
local function bossAttack(beast: Beast, now: number, distance: number)
	local def = beast.def
	local fury = beast.hp < def.hp * 0.5
	if fury and not beast.summoned then
		beast.summoned = true
		for i = 1, 3 do
			local a = i * math.pi * 2 / 3
			local spot = beast.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * (def.radius + 10)
			if standable(Defs[MINION[beast.kind]], spot.X, spot.Z) then
				create(MINION[beast.kind], spot, true)
			end
		end
	end
	local pace = if fury then 0.8 else 1
	setState(beast, "windup")
	if distance < def.radius + def.attackRange * 0.7 and random:NextNumber() < 0.65 then
		telegraph(beast.pos + beast.face * def.radius * 0.7, def.radius + 9, 1.1 * pace, def.damage, beast)
		beast.busyUntil = now + 1.5 * pace
	elseif random:NextNumber() < 0.5 then
		for i = 1, 5 do
			local spot = beast.pos + beast.face * (def.radius + i * 11)
			telegraph(spot, 8, (0.8 + i * 0.16) * pace, def.damage * 0.9, beast)
		end
		beast.busyUntil = now + 2 * pace
	else
		for _, player in Players:GetPlayers() do
			local root = rootOf(player)
			if root and (root.Position - beast.pos).Magnitude < 140 then
				telegraph(root.Position, 9, 1.2 * pace, def.damage * 0.8, beast)
				for _ = 1, if fury then 3 else 2 do
					local a = random:NextNumber(0, math.pi * 2)
					local near = root.Position
						+ Vector3.new(math.cos(a), 0, math.sin(a)) * random:NextNumber(10, 20)
					telegraph(near, 7, random:NextNumber(1.3, 1.9) * pace, def.damage * 0.8, beast)
				end
			end
		end
		beast.busyUntil = now + 1.7 * pace
	end
	beast.nextAttack = beast.busyUntil + def.attackEvery * pace
end

local function strike(beast: Beast, now: number, target: Player)
	beast.nextAttack = now + beast.def.attackEvery
	beast.busyUntil = now + WINDUP
	setState(beast, "windup")
	task.delay(WINDUP, function()
		local root = rootOf(target)
		if not beasts[beast] or not root then
			return
		end
		setState(beast, "attack")
		if (root.Position - beast.pos).Magnitude <= beast.def.attackRange + beast.def.radius + 1.5 then
			Vitals.hurt(target, beast.def.damage, false, beast.pos)
		end
	end)
end

local function think(beast: Beast, dt: number, now: number, nearest: Player?, nearestDistance: number)
	local def = beast.def
	beast.move = 0
	if now < beast.busyUntil then
		return
	end

	if beast.state == "flee" then
		local from = beast.target and rootOf(beast.target)
		if from and now < beast.untilTime then
			local away = flat(beast.pos - from.Position)
			travel(
				beast,
				beast.pos + (if away.Magnitude > 0.1 then away.Unit else beast.face) * 30,
				def.speed * 1.2,
				dt
			)
			return
		end
		beast.target = nil
		setState(beast, "return")
	end

	local target = beast.target
	local root = target and rootOf(target)
	if target then
		local leash = def.leash or math.max(100, def.detect * 2.5)
		local calm = def.patient and now - (beast.blows[target] or 0) > PATIENCE
		if
			not root
			or calm
			or not reachable(beast, root.Position)
			or flat(beast.pos - beast.home).Magnitude > leash
		then
			beast.target, root = nil, nil
			beast.untilTime = now + 3
			setState(beast, "search")
		end
	end

	if target and root then
		local gap = (root.Position - beast.pos).Magnitude
		local toward = flat(root.Position - beast.pos)
		if gap <= def.attackRange + def.radius or (def.boss and gap < 95 and now >= beast.nextAttack) then
			if toward.Magnitude > 0.1 then
				beast.face = toward.Unit
			end
			if now >= beast.nextAttack then
				if def.boss then
					bossAttack(beast, now, gap)
				else
					strike(beast, now, target)
				end
			end
		else
			setState(beast, "chase")
			travel(beast, root.Position, def.speed, dt)
		end
		return
	end

	-- noticing people
	local seen = nearest and rootOf(nearest)
	if seen and nearest and def.treat and nearestDistance < math.max(CURIOUS, def.detect) then
		local calm = flat(seen.AssemblyLinearVelocity).Magnitude <= 20
		if calm and Creatures.curious and Creatures.curious(nearest, beast.kind) then
			-- comes down, turns to look, and waits to be fed
			setState(beast, "settle")
			local x, z = beast.pos.X, beast.pos.Z
			local rest = math.max(WorldDef.heightAt(x, z) + Models.Creatures[beast.kind].ground, -2.5)
			beast.pos = Vector3.new(x, beast.pos.Y + math.clamp(rest - beast.pos.Y, -9 * dt, 9 * dt), z)
			local toward = flat(seen.Position - beast.pos)
			if toward.Magnitude > 1 then
				local turned = flat(beast.face:Lerp(toward.Unit, math.min(1, dt * 3)))
				beast.face = if turned.Magnitude > 0.05 then turned.Unit else toward.Unit
			end
			return
		end
	end
	if beast.state == "settle" then
		beast.untilTime = now + 1
		setState(beast, "idle")
	end
	if nearest and seen and beast.state ~= "return" and reachable(beast, seen.Position) then
		if def.temper == "hostile" and not def.patient and nearestDistance < def.detect then
			for other in beasts do
				if
					other == beast
					or (
						def.pack
						and other.kind == beast.kind
						and not other.target
						and (other.pos - beast.pos).Magnitude < 50
					)
				then
					other.target = nearest
					setState(other, "chase")
				end
			end
			return
		elseif
			def.temper == "wary"
			and nearestDistance < def.detect
			and flat(seen.AssemblyLinearVelocity).Magnitude > 20
		then
			beast.target, beast.untilTime = nearest, now + 3
			setState(beast, "flee")
			return
		end
	end

	if beast.state == "return" then
		if travel(beast, beast.home, def.speed, dt) then
			beast.hp, beast.hurtBy, beast.summoned = def.hp, {}, false
			beast.root:SetAttribute("Hp", beast.hp)
			beast.untilTime = now + 2
			setState(beast, "idle")
		end
	elseif beast.state == "wander" and beast.goal then
		if travel(beast, beast.goal, def.speed * 0.4, dt) or now > beast.untilTime then
			beast.untilTime = now + random:NextNumber(2, 7)
			setState(beast, "idle")
		end
	elseif now > beast.untilTime then
		if beast.state ~= "idle" then
			setState(beast, "return")
		elseif not def.boss then
			local a, d = random:NextNumber(0, math.pi * 2), random:NextNumber(8, 34)
			beast.goal = beast.home + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
			beast.untilTime = now + 9
			setState(beast, "wander")
		end
	end
end

function Creatures.init()
	folder = Instance.new("Folder")
	folder.Name = "Creatures"
	folder.Parent = workspace
end

function Creatures.start()
	World.waitUntilReady()
	for kind, def in Defs do
		for _ = 1, def.count do
			task.spawn(spawnWild, kind)
		end
	end
	while true do
		local dt = task.wait(TICK)
		local now = os.clock()
		local people = {}
		for _, player in Players:GetPlayers() do
			local root = rootOf(player)
			if root then
				people[player] = root.Position
			end
		end
		for beast in table.clone(beasts) do
			local nearest, best = nil, math.huge
			for player, position in people do
				local d = (position - beast.pos).Magnitude
				if d < best then
					nearest, best = player, d
				end
			end
			if beasts[beast] and (best < AWAKE or beast.state == "return") then
				local ok, err = pcall(think, beast, dt, now, nearest, best)
				if not ok then
					warn(`[Creatures] {beast.kind}: {err}`)
				end
				local at = CFrame.lookAlong(beast.pos, beast.face)
				if beast.root.CFrame ~= at then
					beast.root.CFrame = at
				end
			end
		end
	end
end

return Creatures
