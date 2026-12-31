--!strict
-- Player side of a fight. Clients say what they try; reach, cooldowns, stamina,
-- ammunition and damage are all worked out here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Rules = require(Shared.Util.Rules)
local Creatures = require(script.Parent.Creatures)
local Net = require(script.Parent.Net)
local Profiles = require(script.Parent.Profiles)
local Vitals = require(script.Parent.Vitals)

type State = { melee: number, shot: number, dodge: number, safe: number, blocking: boolean }

local Combat = {}
local C = Config.Combat
local MELEE_COST = 5
local LAG = 0.05 -- forgives network jitter between two honest swings
local states: { [Player]: State } = {}
local random = Random.new()

local function ready(player: Player): (any, State?, BasePart?)
	local profile, state, character = Profiles.get(player), states[player], player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if
		not profile
		or not state
		or not humanoid
		or humanoid.Health <= 0
		or not root
		or not root:IsA("BasePart")
	then
		return nil, nil, nil
	end
	return profile, state, root
end

local function setBlocking(player: Player, state: State, on: boolean)
	state.blocking = on
	Vitals.slowed[player] = if on then true else nil
	player:SetAttribute("Blocking", on)
end

local function attack(player: Player)
	local profile, state, root = ready(player)
	if not profile or not state or not root or state.blocking or Vitals.burden[player] then
		return
	end
	local weapon = Items[profile.equipped.weapon]
	local now = os.clock()
	if not weapon or now < state.melee - LAG or not Vitals.spend(player, MELEE_COST) then
		return
	end
	state.melee = now + (weapon.cooldown or 0.6)
	local reach = weapon.reach or 8
	local facing = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	for beast in table.clone(Creatures.all()) do
		local offset = beast.pos - root.Position
		local level = offset * Vector3.new(1, 0, 1)
		if level.Magnitude - beast.def.radius <= reach and math.abs(offset.Y) <= reach + beast.def.radius then
			local inside = level.Magnitude < beast.def.radius + 1
			if inside or level.Unit:Dot(facing) >= C.MeleeArc then
				local amount, crit = Rules.damage(profile, profile.equipped.weapon, random:NextNumber())
				Creatures.damage(beast, player, amount, crit)
			end
		end
	end
end

local function shoot(player: Player, aim: Vector3)
	local profile, state, root = ready(player)
	if not profile or not state or not root or state.blocking or Vitals.burden[player] then
		return
	end
	local bow = Items[profile.equipped.bow]
	local now = os.clock()
	if not bow or now < state.shot - LAG then
		return
	end
	local from = root.Position + Vector3.new(0, 1.4, 0)
	local path = aim - from
	if path.Magnitude < 1 then
		return
	end
	if not Rules.take(profile, "arrow", 1) then
		Net.fire(player, "Notify", "No arrows left. A potter's wheel can make more.", "info")
		return
	end
	state.shot = now + (bow.cooldown or 0.8)
	Profiles.changed(player)

	local direction = path.Unit
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character :: any }
	local wall = workspace:Raycast(from, direction * C.ShotRange, params)
	local range = if wall then wall.Distance else C.ShotRange
	local hit, hitAt = nil, range
	for beast in Creatures.all() do
		local along = (beast.pos - from):Dot(direction)
		if along > 0 and along - beast.def.radius < hitAt then
			local miss = (from + direction * along - beast.pos).Magnitude
			if miss <= beast.def.radius + 0.8 then
				hit, hitAt = beast, math.max(0, along - beast.def.radius)
			end
		end
	end
	Net.fireAll("Shot", from, from + direction * hitAt)
	if hit then
		local amount, crit = Rules.damage(profile, profile.equipped.bow, random:NextNumber())
		Creatures.damage(hit, player, amount, crit)
	end
end

local function dodge(player: Player)
	local profile, state = ready(player)
	local now = os.clock()
	if profile and state and Vitals.pace[player] ~= nil then
		-- in the saddle it is the animal that rolls, and only in the air
		if now >= state.dodge - LAG and Vitals.roll and Vitals.roll(player) then
			state.dodge = now + Config.Mount.RollCooldown
			state.safe = now + C.DodgeIFrames + 0.1
		end
		return
	end
	if
		not profile
		or not state
		or now < state.dodge - LAG
		or not Vitals.spend(player, Config.Vitals.DodgeCost)
	then
		return
	end
	state.dodge = now + C.DodgeCooldown
	state.safe = now + C.DodgeIFrames
	setBlocking(player, state, false)
end

function Combat.init()
	Net.on("Attack", 6, 6, {}, attack)
	Net.on("Shoot", 4, 4, { Net.vector(6000) }, shoot)
	Net.on("Dodge", 3, 3, {}, dodge)
	Net.on("Block", 10, 10, { Net.boolean }, function(player, on)
		local profile, state = ready(player)
		if profile and state then
			setBlocking(player, state, on)
		end
	end)
	Vitals.guard = function(player, from, amount)
		local state, character = states[player], player.Character
		if not state or not character then
			return nil
		elseif os.clock() < state.safe then
			return "dodge"
		elseif state.blocking then
			local pivot = character:GetPivot()
			local toward = (from - pivot.Position) * Vector3.new(1, 0, 1)
			local inFront = toward.Magnitude < 0.5 or toward.Unit:Dot(pivot.LookVector) > 0
			if inFront and Vitals.spend(player, amount * 0.7) then
				return "block"
			end
			setBlocking(player, state, false)
		end
		return nil
	end
	Profiles.onLoaded(function(player)
		states[player] = { melee = 0, shot = 0, dodge = 0, safe = 0, blocking = false }
	end)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
end

return Combat
