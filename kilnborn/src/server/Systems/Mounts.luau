--!strict
-- Taming and riding. The rider's own character stays the physics body, so the
-- client steers it; the server owns bonds, stamina, speed limits and whether
-- anyone is mounted at all.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Defs = require(Shared.Creatures)
local Items = require(Shared.Items)
local Riding = require(Shared.Util.Riding)
local Rules = require(Shared.Util.Rules)
local WorldDef = require(Shared.WorldDef)
local Creatures = require(script.Parent.Creatures)
local Net = require(script.Parent.Net)
local Profiles = require(script.Parent.Profiles)
local Vitals = require(script.Parent.Vitals)

type Ride = {
	kind: string,
	character: Model,
	hip: number,
	stamina: number,
	max: number,
	tired: boolean,
	tiredAt: number,
}
type Pace = { at: Vector3?, since: number, strikes: number, good: Vector3? }

local Mounts = {}
local TICK = 0.1
local REACH = 16
local M = Config.Mount
local rides: { [Player]: Ride } = {}
local called: { [Player]: number } = {}
local paces: { [Player]: Pace } = {}
local tameable: { [string]: boolean } = {}

local function body(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if
		character
		and character:GetAttribute("Dressed")
		and humanoid
		and humanoid.Health > 0
		and root
		and root:IsA("BasePart")
	then
		return character, humanoid, root
	end
	return nil, nil, nil
end

local function floorBelow(character: Model, root: BasePart, reach: number): boolean
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.IgnoreWater = true
	return workspace:Raycast(root.Position, Vector3.new(0, -reach, 0), params) ~= nil
end

function Mounts.dismount(player: Player)
	local ride = rides[player]
	if not ride then
		return
	end
	rides[player], Vitals.pace[player] = nil, nil
	local humanoid = ride.character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.HipHeight = ride.hip
	end
	ride.character:SetAttribute("Mount", nil)
	ride.character:SetAttribute("MountMode", nil)
	for _, name in { "MountStamina", "MountMax", "MountTired", "MountSpeed" } do
		player:SetAttribute(name, nil)
	end
end

local function deepAt(position: Vector3): boolean
	return WorldDef.heightAt(position.X, position.Z) < -5
end

local function mount(player: Player, kind: string)
	local character, humanoid, root = body(player)
	if not character or not humanoid or not root or rides[player] then
		return
	end
	local limits = Riding.limits(kind)
	local _, high = Riding.perch(kind)
	local ride: Ride = {
		kind = kind,
		character = character,
		hip = humanoid.HipHeight,
		stamina = limits.stamina,
		max = limits.stamina,
		tired = false,
		tiredAt = 0,
	}
	rides[player] = ride
	humanoid.HipHeight = high - root.Size.Y / 2
	character:SetAttribute("MountMode", "ground")
	character:SetAttribute("Mount", kind)
end

-- A treat, offered slowly. The last one wins the animal over.
local function offer(player: Player, beast: Creatures.Beast)
	local profile = Profiles.get(player)
	local _, _, root = body(player)
	if not profile or not root or beast.hp <= 0 or (root.Position - beast.pos).Magnitude > REACH + 4 then
		return
	end
	local kind, def = beast.kind, beast.def
	local treat = def.treat :: string
	if profile.mounts[kind] then
		Net.fire(player, "Notify", `A {def.name} already answers your whistle.`, "info")
		return
	end
	if not Rules.take(profile, treat, 1) then
		Net.fire(player, "Notify", `It sniffs your empty hand. It wants a {Items[treat].name}.`, "info")
		return
	end
	local need = Riding.treatsNeeded(Rules.skill(profile, "soft_voice"))
	local given = (profile.bonding[kind] or 0) + 1
	if given < need then
		profile.bonding[kind] = given
		Net.fire(player, "Notify", `The {def.name} eats from your hand. {given} of {need}.`, "loot")
	else
		profile.bonding[kind] = nil
		profile.mounts[kind] = 1
		Rules.progress(profile, "bond", kind, 1)
		Net.fire(
			player,
			"Notify",
			`The {def.name} lets you climb on. It will answer your whistle now.`,
			"level"
		)
		Creatures.release(beast)
		mount(player, kind)
	end
	Profiles.changed(player)
end

local function invite(beast: Creatures.Beast)
	local def = beast.def
	if not def.mount or not def.treat then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = def.name
	prompt.ActionText = "Offer " .. Items[def.treat].name
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = REACH
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		if Net.allow(player, "Offer", 2, 2) then
			offer(player, beast)
		end
	end)
	prompt.Parent = beast.root
end

local function step(player: Player, ride: Ride, dt: number)
	local profile = Profiles.get(player)
	local character, _, root = body(player)
	if not profile or not character or not root or character ~= ride.character then
		Mounts.dismount(player)
		return
	end
	local limits = Riding.limits(ride.kind)
	local above, high = Riding.perch(ride.kind)
	local position = root.Position
	local belly = position.Y - above
	local deep = deepAt(position)

	local mode: Riding.Mode = "ground"
	if limits.swim > 0 and deep and belly < 1.5 then
		mode = "water"
	elseif not floorBelow(character, root, high + 3) and not (deep and belly < 1) then
		mode = "air"
	end
	if limits.swim == 0 and deep and belly < -2.5 then
		Mounts.dismount(player)
		Net.fire(player, "Notify", `Your {Defs[ride.kind].name} will not swim.`, "info")
		return
	end

	local moving = root.AssemblyLinearVelocity.Magnitude > 3
	local boost = Vitals.wantsSprint(player) and not ride.tired
	local flying = mode == "air" and limits.fly > 0
	local effortMode: Riding.Mode = if mode == "air" and not flying then "ground" else mode
	local change = Riding.effort(effortMode, boost, moving, Rules.skill(profile, "deep_lungs"))
	ride.stamina = math.clamp(ride.stamina + change * dt, 0, ride.max)
	if ride.stamina <= 0 and not ride.tired then
		ride.tired, ride.tiredAt = true, position.Y
	elseif ride.tired and ride.stamina >= ride.max * 0.35 then
		ride.tired = false
	end
	-- A tired mount only comes down.
	if ride.tired and flying then
		if position.Y > ride.tiredAt + 14 then
			Mounts.dismount(player)
			return
		end
		ride.tiredAt = math.min(ride.tiredAt, position.Y)
	end

	local reins = Rules.skill(profile, "true_reins")
	local glide: Riding.Mode = if limits.fly > 0 then "air" else "water"
	Vitals.pace[player] = Riding.speed(ride.kind, "ground", boost, reins)
	character:SetAttribute("MountMode", mode)
	player:SetAttribute("MountStamina", math.floor(ride.stamina + 0.5))
	player:SetAttribute("MountMax", ride.max)
	player:SetAttribute("MountTired", ride.tired)
	player:SetAttribute("MountSpeed", Riding.speed(ride.kind, glide, boost, reins))
end

-- Anyone who keeps covering ground faster than they could is put back.
local function watchPace(player: Player, now: number)
	local pace = paces[player]
	local _, _, root = body(player)
	if not pace or not root then
		return
	end
	local flat = root.Position * Vector3.new(1, 0, 1)
	if pace.at and now - pace.since < 1 then
		return
	end
	if pace.at then
		local ride = rides[player]
		local limit = 40 -- sprinting with a dodge in it
		if ride then
			local top = Riding.limits(ride.kind)
			limit = math.max(limit, top.walk, top.fly, top.swim) * 1.21
		end
		local went = (flat - pace.at).Magnitude / (now - pace.since)
		if went > limit * M.MaxSpeedTolerance then
			pace.strikes += 1
			if pace.strikes >= 3 and pace.good then
				pace.strikes = 0
				Mounts.dismount(player)
				root.AssemblyLinearVelocity = Vector3.zero;
				(player.Character :: Model):PivotTo(CFrame.new(pace.good))
				flat = pace.good * Vector3.new(1, 0, 1)
			end
		else
			pace.strikes = 0
			pace.good = root.Position
		end
	end
	pace.at, pace.since = flat, now
end

function Mounts.init()
	for kind, def in Defs do
		if def.mount then
			tameable[kind] = true
		end
	end
	Creatures.onSpawn(invite)
	Creatures.curious = function(player, kind)
		local profile = Profiles.get(player)
		local treat = Defs[kind].treat
		return profile ~= nil
			and treat ~= nil
			and not profile.mounts[kind]
			and not rides[player]
			and Rules.has(profile, treat, 1)
	end
	Net.on("CallMount", 2, 3, { Net.keyOf(tameable) }, function(player, kind)
		local profile = Profiles.get(player)
		local _, _, root = body(player)
		local now = os.clock()
		if not profile or not root or not profile.mounts[kind] or rides[player] then
			return
		end
		local name = Defs[kind].name
		if now < (called[player] or 0) then
			Net.fire(player, "Notify", `The {name} is still on its way back.`, "info")
			return
		end
		local swims = Riding.limits(kind).swim > 0
		if swims ~= (deepAt(root.Position) and root.Position.Y < 4) then
			Net.fire(
				player,
				"Notify",
				if swims
					then `The {name} waits for you in deep water.`
					else `The {name} will not come out over water.`,
				"info"
			)
			return
		end
		called[player] = now + M.CallCooldown
		mount(player, kind)
	end)
	Net.on("Dismount", 3, 3, {}, function(player)
		if rides[player] then
			called[player] = os.clock() + M.CallCooldown
			Mounts.dismount(player)
		end
	end)
	Profiles.onLoaded(function(player)
		paces[player] = { at = nil, since = 0, strikes = 0, good = nil }
		-- Shops and crafting arrive in stage 4. Until then Studio sessions get
		-- treats, so taming can be played. Live servers never do.
		local profile = Profiles.get(player)
		if profile and RunService:IsStudio() then
			for kind in tameable do
				local treat = Defs[kind].treat :: string
				if not Rules.has(profile, treat, 3) then
					Rules.give(profile, treat, 3)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		rides[player], called[player], paces[player], Vitals.pace[player] = nil, nil, nil, nil
	end)
end

function Mounts.start()
	while true do
		local dt = task.wait(TICK)
		local now = os.clock()
		for player, ride in table.clone(rides) do
			local ok, err = pcall(step, player, ride, dt)
			if not ok then
				warn(`[Mounts] {player.Name}: {err}`)
			end
		end
		for player in paces do
			watchPace(player, now)
		end
	end
end

return Mounts
