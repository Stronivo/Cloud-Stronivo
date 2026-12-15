--!strict
-- Speed stat: the treadmill in your own base (server tick, position based), the
-- speed track (gates in order + minimum lap time), speed orbs, WalkSpeed from Speed,
-- and buying treadmill tiers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Format = require(Shared.Format)
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)
local Signal = require(Shared.Signal)
local Treadmills = require(Shared.Config.Treadmills)

local DataService = require(script.Parent.DataService)
local MapBuilder = require(script.Parent.MapBuilder)
local StateService = require(script.Parent.StateService)
local Character = require(script.Parent.Parent.Util.Character)
local Live = require(script.Parent.Parent.Util.Live)
local Notify = require(script.Parent.Parent.Util.Notify)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)

type TrackState = { nextGate: number, lapStart: number }

local SpeedService = {
	SpeedChanged = Signal.new() :: Signal.Signal<Player, number>,
}

-- Training ticks run several times a second so Speed climbs smoothly; the per-tier
-- rate (speedPerTick, per second) is split across ticks with a fractional carry.
local TRAINING_TICK = 0.25

local track: { [Player]: TrackState } = {}
local trainingCarry: { [Player]: number } = {}
local buyLimiter = RateLimiter.new(3, 1)
local random = Random.new()
local orbsFolder: Folder

local function tierBonus(data: { treadmillTier: number }): number
	return data.treadmillTier * data.treadmillTier
end

function SpeedService.addSpeed(player: Player, amount: number): number
	local data = DataService.get(player)
	if not data or amount <= 0 then
		return 0
	end
	local gained =
		math.floor(amount * Economy.speedMultiplier(data.rebirths) * Live.speedMultiplier(player))
	data.speed += gained
	StateService.markDirty(player)
	SpeedService.SpeedChanged:Fire(player, data.speed)
	SpeedService.applyWalkSpeed(player)
	return gained
end

function SpeedService.applyWalkSpeed(player: Player)
	local data = DataService.get(player)
	local humanoid = Character.humanoid(player)
	if not data or not humanoid then
		return
	end
	local walk = Economy.walkSpeed(data.speed)
	if player:GetAttribute("Carrying") == "stolen" then
		walk *= Economy.CARRY_SLOWDOWN
	end
	humanoid.WalkSpeed = walk
end

---------------------------------------------------------------------------
-- Treadmills

-- Each base has one treadmill. Standing in its TrainingZone (only your own base)
-- trains you automatically: no button, no movement needed. The client plays the
-- run-in-place animation; the server only trusts the character's position.

local function inZone(zone: BasePart, position: Vector3): boolean
	local p = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size / 2
	return math.abs(p.X) <= half.X
		and math.abs(p.Z) <= half.Z
		and p.Y >= -half.Y - 1
		and p.Y <= half.Y
end

function SpeedService.isTraining(player: Player): boolean
	local plotIndex = player:GetAttribute("PlotIndex")
	local plot = if type(plotIndex) == "number" then MapBuilder.plots[plotIndex] else nil
	local root = Character.root(player)
	local humanoid = Character.humanoid(player)
	return plot ~= nil
		and root ~= nil
		and humanoid ~= nil
		and humanoid.Health > 0
		and inZone(plot.trainingZone, root.Position)
end

local function trainingTick()
	for player, data in DataService.loadedPlayers() do
		local training = SpeedService.isTraining(player)
		if player:GetAttribute("Training") ~= training then
			player:SetAttribute("Training", training)
		end
		if training then
			local def = Treadmills.get(data.treadmillTier) or Treadmills.get(1)
			if def then
				local carry = (trainingCarry[player] or 0) + def.speedPerTick * TRAINING_TICK
				local whole = math.floor(carry)
				trainingCarry[player] = carry - whole
				if whole > 0 then
					SpeedService.addSpeed(player, whole)
				end
			end
		else
			trainingCarry[player] = nil
		end
	end
end

---------------------------------------------------------------------------
-- Track

local function onGate(player: Player, gate: number)
	local data = DataService.get(player)
	if not data then
		return
	end
	local state = track[player]
	if not state then
		state = { nextGate = 1, lapStart = 0 }
		track[player] = state
	end
	local total = #MapBuilder.gates
	local now = os.clock()
	if gate == 1 and state.nextGate > total then
		local lapTime = now - state.lapStart
		if lapTime >= Economy.TRACK_MIN_LAP_SECONDS then
			local gained = SpeedService.addSpeed(player, Economy.TRACK_LAP_BONUS * tierBonus(data))
			Notify.send(
				player,
				string.format("Lap in %.1fs! +%s Speed", lapTime, Format.short(gained)),
				"good"
			)
		end
		state.nextGate = 2
		state.lapStart = now
	elseif gate == 1 then
		state.nextGate = 2
		state.lapStart = now
	elseif gate == state.nextGate then
		state.nextGate += 1
	end
	player:SetAttribute("NextGate", if state.nextGate > total then 1 else state.nextGate)
end

---------------------------------------------------------------------------
-- Orbs

local function spawnOrb()
	local angle = random:NextNumber(0, math.pi * 2)
	local radius = random:NextNumber(60, Layout.TRACK_INNER - 8)
	local position = Vector3.new(math.cos(angle) * radius, 3, math.sin(angle) * radius)
	local orb = Instance.new("Part")
	orb.Name = "SpeedOrb"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(2.5, 2.5, 2.5)
	orb.Anchored = true
	orb.CanCollide = false
	orb.Material = Enum.Material.Neon
	orb.Color = Color3.fromRGB(47, 164, 255)
	orb.Position = position
	local light = Instance.new("PointLight")
	light.Color = orb.Color
	light.Range = 8
	light.Parent = orb
	local taken = false
	orb.Touched:Connect(function(hit)
		if taken then
			return
		end
		local player = Character.playerFromPart(hit)
		local data = player and DataService.get(player)
		local playerPosition = player and Character.position(player)
		if not player or not data or not playerPosition then
			return
		end
		if (playerPosition - orb.Position).Magnitude > Economy.ORB_PICKUP_DISTANCE then
			return
		end
		taken = true
		local gained = SpeedService.addSpeed(player, Economy.ORB_SPEED * tierBonus(data))
		Notify.send(player, "+" .. Format.short(gained) .. " Speed", "good")
		orb:Destroy()
		task.delay(Economy.ORB_RESPAWN, spawnOrb)
	end)
	orb.Parent = orbsFolder
end

---------------------------------------------------------------------------

local function buyTreadmill(player: Player, tier: unknown)
	if not buyLimiter:allow(player) or type(tier) ~= "number" then
		return
	end
	local data = DataService.get(player)
	local def = Treadmills.get(math.floor(tier))
	if not data or not def then
		return
	end
	if def.tier ~= data.treadmillTier + 1 then
		Notify.send(player, "Buy the previous treadmill first.", "bad")
		return
	end
	if data.speed < def.speedRequired then
		Notify.send(player, "You need " .. Format.short(def.speedRequired) .. " Speed.", "bad")
		return
	end
	if data.coins < def.price then
		Notify.send(player, "You need " .. Format.coins(def.price), "bad")
		return
	end
	data.coins -= def.price
	data.treadmillTier = def.tier
	StateService.markDirty(player)
	Notify.send(player, def.name .. " unlocked!", "good")
end

function SpeedService.init(_self: any)
	orbsFolder = Instance.new("Folder")
	orbsFolder.Name = "SpeedOrbs"
	orbsFolder.Parent = MapBuilder.root

	Remotes.event("BuyTreadmill").OnServerEvent:Connect(buyTreadmill)

	DataService.ProfileLoaded:Connect(function(player)
		SpeedService.applyWalkSpeed(player)
	end)
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Humanoid", 5)
			SpeedService.applyWalkSpeed(player)
		end)
		player:GetAttributeChangedSignal("Carrying"):Connect(function()
			SpeedService.applyWalkSpeed(player)
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, player in Players:GetPlayers() do
		hook(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		track[player] = nil
		trainingCarry[player] = nil
	end)
end

function SpeedService.start(_self: any)
	for _, gate in MapBuilder.gates do
		local index = gate:GetAttribute("GateIndex") :: number
		local debounce: { [Player]: number } = {}
		gate.Touched:Connect(function(hit)
			local player = Character.playerFromPart(hit)
			if player and os.clock() - (debounce[player] or 0) > 0.5 then
				debounce[player] = os.clock()
				onGate(player, index)
			end
		end)
	end
	for _ = 1, Economy.ORB_MAX do
		spawnOrb()
	end
	task.spawn(function()
		while true do
			task.wait(TRAINING_TICK)
			local ok, err = pcall(trainingTick)
			if not ok then
				warn("[SpeedService] " .. tostring(err))
			end
		end
	end)
end

return SpeedService
