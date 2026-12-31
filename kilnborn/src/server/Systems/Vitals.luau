--!strict
-- Health, stamina, air and heat. Clients only say "I would like to sprint".
-- Values reach the HUD as player attributes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Rules = require(Shared.Util.Rules)
local WorldDef = require(Shared.WorldDef)
local Avatar = require(script.Parent.Avatar)
local LobbyDef = require(Shared.LobbyDef)
local Net = require(script.Parent.Net)
local Place = require(script.Parent.Place)
local Profiles = require(script.Parent.Profiles)

type State = {
	stamina: number,
	air: number,
	wantsSprint: boolean,
	winded: boolean,
	hurtAt: number,
	heatTick: number,
	drownTick: number,
	character: Model?,
}

local Vitals = {}
local V = Config.Vitals
local TICK = 0.1
local HEAT_EVERY, HEAT_DAMAGE = 0.5, 9
local WORLD_EDGE = Config.World.Size / 2 - 24
local states: { [Player]: State } = {}
-- what a player may set for themselves, and to what
local SETTINGS: { [string]: Net.Check } = {
	music = Net.number(0, 1),
	sfx = Net.number(0, 1),
	shake = Net.boolean,
	detail = Net.keyOf({ auto = true, full = true, light = true }),
}

-- Combat fills these in: how a hit from `from` is met, and who moves slowly.
Vitals.guard = nil :: ((Player, Vector3, number) -> string?)?
Vitals.slowed = {} :: { [Player]: boolean }
-- Company sets the pace of anyone with something in their arms.
Vitals.burden = {} :: { [Player]: number }
-- Mounts answers this: may this rider roll out of the way right now?
Vitals.roll = nil :: ((Player) -> boolean)?
-- Mounts sets the walking speed of anyone in the saddle here.
Vitals.pace = {} :: { [Player]: number }

function Vitals.wantsSprint(player: Player): boolean
	local state = states[player]
	return state ~= nil and state.wantsSprint
end

local function fresh(player: Player): State
	local profile = Profiles.get(player)
	return {
		stamina = if profile then Rules.maxStamina(profile) else V.MaxStamina,
		air = V.MaxAir,
		wantsSprint = false,
		winded = false,
		hurtAt = 0,
		heatTick = 0,
		drownTick = 0,
		character = nil,
	}
end

-- Every point of damage to a player goes through here. Returns what was dealt.
function Vitals.hurt(player: Player, amount: number, heat: boolean?, from: Vector3?): number
	local profile, state, character = Profiles.get(player), states[player], player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not profile or not state or not humanoid or humanoid.Health <= 0 then
		return 0
	end
	local met = if from and Vitals.guard then Vitals.guard(player, from, amount) else nil
	if met == "dodge" then
		return 0
	end
	local dealt = Rules.mitigate(profile, amount, met == "block", heat == true)
	state.hurtAt = os.clock()
	humanoid.Health = math.max(0, humanoid.Health - dealt)
	Net.fire(player, "Hit", character:GetPivot().Position, dealt, false, true)
	return dealt
end

-- Food and mending. False when nothing would change.
function Vitals.restore(player: Player, health: number, stamina: number): boolean
	local profile, state, character = Profiles.get(player), states[player], player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not profile or not state or not humanoid or humanoid.Health <= 0 then
		return false
	end
	local full = Rules.maxStamina(profile)
	local helps = (health > 0 and humanoid.Health < humanoid.MaxHealth - 0.5)
		or (stamina > 0 and state.stamina < full - 0.5)
	if helps then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + health)
		state.stamina = math.min(full, state.stamina + stamina)
		state.winded = false
	end
	return helps
end

-- Spends stamina if there is enough of it.
function Vitals.spend(player: Player, amount: number): boolean
	local state = states[player]
	if not state or state.stamina < amount then
		return false
	end
	state.stamina -= amount
	return true
end

local function setAttribute(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function step(player: Player, state: State, dt: number)
	local profile, character = Profiles.get(player), player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not profile or not character or not humanoid or not root then
		return
	end
	if not character:GetAttribute("Dressed") then
		return
	end
	if state.character ~= character then
		state.character = character
		state.stamina, state.air = Rules.maxStamina(profile), V.MaxAir
		state.winded, state.heatTick, state.drownTick = false, 0, 0
		humanoid.MaxHealth = Rules.maxHealth(profile)
		humanoid.Health = humanoid.MaxHealth
		humanoid.UseJumpPower = true
	end
	if humanoid.Health <= 0 then
		return
	end

	local now, position = os.clock(), root.Position
	local flat = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local maxStamina = Rules.maxStamina(profile)
	humanoid.MaxHealth = Rules.maxHealth(profile)
	humanoid.JumpPower = 50 + Rules.skill(profile, "rope_hand")

	-- stamina: once empty, a third must return before sprinting again
	local riding = Vitals.pace[player]
	local sprinting = not riding and state.wantsSprint and not state.winded and state.stamina > 0
	if sprinting and flat.Magnitude > 3 then
		state.stamina =
			math.max(0, state.stamina - V.SprintCost * (1 - Rules.skill(profile, "light_foot")) * dt)
		state.winded = state.stamina <= 0
	else
		state.stamina = math.min(maxStamina, state.stamina + V.StaminaRegen * dt)
		if state.winded and state.stamina >= maxStamina / 3 then
			state.winded = false
		end
	end
	local speed = if sprinting and not state.winded then V.SprintSpeed else V.WalkSpeed
	if riding then
		speed = riding
	elseif Vitals.slowed[player] then
		speed = 8
	elseif Vitals.burden[player] then
		speed = Vitals.burden[player]
	end
	if humanoid.WalkSpeed ~= speed then
		humanoid.WalkSpeed = speed
	end

	if not Place.onIsland(player) then
		if position.Y < LobbyDef.Floor - 45 then
			root.AssemblyLinearVelocity = Vector3.zero
			character:PivotTo(CFrame.new(Avatar.yard()))
		end
		return
	end
	local floor = WorldDef.heightAt(position.X, position.Z)

	-- air
	local head = position.Y + 1.6
	if head < Config.World.WaterLevel and floor < position.Y then
		state.air = math.max(0, state.air - dt)
		if state.air <= 0 then
			state.drownTick += dt
			if state.drownTick >= 1 then
				state.drownTick -= 1
				Vitals.hurt(player, V.DrownDamage)
			end
		end
	else
		state.air = math.min(V.MaxAir, state.air + dt * V.MaxAir / 4)
		state.drownTick = 0
	end

	-- lava
	local feet = position.Y - humanoid.HipHeight - root.Size.Y / 2
	local burning = feet < floor + 2.5 and WorldDef.isLava(position.X, position.Z)
	if burning then
		state.heatTick += dt
		if state.heatTick >= HEAT_EVERY then
			state.heatTick -= HEAT_EVERY
			Vitals.hurt(player, HEAT_DAMAGE, true)
		end
	else
		state.heatTick = HEAT_EVERY -- the first touch always burns
	end

	if now - state.hurtAt > V.RegenDelay and humanoid.Health < humanoid.MaxHealth then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + V.HealthRegen * dt)
	end

	-- the open sea and anything under the world send you home
	if math.max(math.abs(position.X), math.abs(position.Z)) > WORLD_EDGE or position.Y < floor - 40 then
		root.AssemblyLinearVelocity = Vector3.zero
		character:PivotTo(CFrame.new(Avatar.haven(player, position)))
		Net.fire(player, "Notify", "The tide turns you back toward home.", "info")
	end

	local region = WorldDef.regionAt(position.X, position.Z)
	if not profile.regions[region] then
		profile.regions[region] = true
		Profiles.changed(player)
	end

	setAttribute(player, "Region", region)
	setAttribute(player, "Stamina", math.floor(state.stamina + 0.5))
	setAttribute(player, "MaxStamina", maxStamina)
	setAttribute(player, "Air", math.floor(state.air * 2 + 0.5) / 2)
	setAttribute(player, "Winded", state.winded)
	setAttribute(player, "Burning", burning)
end

function Vitals.init()
	Net.on("Sprint", 12, 12, { Net.boolean }, function(player, wants)
		local state = states[player]
		if state then
			state.wantsSprint = wants
		end
	end)
	Net.on("SetSetting", 6, 10, { Net.keyOf(SETTINGS), Net.any }, function(player, name, value)
		local profile = Profiles.get(player)
		if profile and SETTINGS[name](value) then
			(profile.settings :: any)[name] = value
			Profiles.changed(player)
		end
	end)
	Profiles.onLoaded(function(player)
		states[player] = fresh(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		states[player], Vitals.slowed[player], Vitals.burden[player] = nil, nil, nil
	end)
end

function Vitals.start()
	while true do
		local dt = task.wait(TICK)
		for player, state in states do
			local ok, err = pcall(step, player, state, dt)
			if not ok then
				warn(`[Vitals] {player.Name}: {err}`)
			end
		end
	end
end

return Vitals
