--!strict
-- Wild Papa families. In the hub and in every world a big parent Papa guards its
-- baby. Hold E on the baby to catch it: the parent chases you. Reach your base and
-- the baby is yours (it grows up there); get caught and the baby runs back home.
-- Rarer families have faster parents, so Speed training decides what you can catch.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Growth = require(Shared.Config.Growth)
local Layout = require(Shared.Layout)
local Papas = require(Shared.Config.Papas)
local PapaModels = require(Shared.PapaModels)
local Rarity = require(Shared.Rarity)
local Remotes = require(Shared.Remotes)

local CarryService = require(script.Parent.CarryService)
local MapBuilder = require(script.Parent.MapBuilder)
local PlotService = require(script.Parent.PlotService)
local Character = require(script.Parent.Parent.Util.Character)
local Notify = require(script.Parent.Parent.Util.Notify)

local WildService = {}

local PARENT_SCALE = 1.6
local BABY_SCALE = Growth.STAGES[1].scale
local CATCH_DISTANCE = 4.5 -- parent reaching the thief
local LEASH = 220 -- parent gives up this far from home
local CHASE_TIME = 25 -- seconds before the parent gives up
local HEAD_START = 1.5 -- seconds the parent only glares before it runs
local RETURN_SPEED = 12
local RESPAWN_SECONDS = 20
local CARRY_TIMEOUT = 90

-- Parent running speed by rarity (players walk at 16 and get faster with Speed).
local PARENT_SPEED: { [string]: number } = {
	Common = 13,
	Uncommon = 15,
	Rare = 18,
	Epic = 22,
	Legendary = 26,
	Mythic = 30,
	Secret = 34,
}

type Family = {
	world: string,
	home: CFrame, -- parent's standing spot (feet level), facing out
	parent: Model?,
	baby: Model?,
	def: Papas.PapaDef?,
	golden: boolean,
	thief: Player?,
	chaseStart: number,
	returning: boolean,
	busy: boolean, -- a baby is being carried away
}

local families: { Family } = {}
local folder: Folder
local random = Random.new()

local function rollDef(world: string): Papas.PapaDef?
	local pool = Papas.forWorld(world)
	local total = 0
	for _, def in pool do
		total += Rarity.get(def.rarity).weight
	end
	if total <= 0 then
		return pool[1]
	end
	local pick = random:NextNumber(0, total)
	for _, def in pool do
		pick -= Rarity.get(def.rarity).weight
		if pick <= 0 then
			return def
		end
	end
	return pool[#pool]
end

local function feetCFrame(home: CFrame, def: Papas.PapaDef, scale: number): CFrame
	return home * CFrame.new(0, PapaModels.FOOT_OFFSET * def.scale * scale, 0)
end

local function setChasing(family: Family, on: boolean)
	local parent = family.parent
	if not parent then
		return
	end
	local glow = parent:FindFirstChild("AngryGlow")
	if on and not glow then
		local highlight = Instance.new("Highlight")
		highlight.Name = "AngryGlow"
		highlight.FillColor = Color3.fromRGB(255, 40, 40)
		highlight.FillTransparency = 0.6
		highlight.OutlineColor = Color3.fromRGB(255, 80, 60)
		highlight.Parent = parent
		local gui = Instance.new("BillboardGui")
		gui.Name = "Alert"
		gui.Size = UDim2.fromOffset(60, 60)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)
		gui.AlwaysOnTop = true
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = "!"
		label.TextScaled = true
		label.FontFace =
			Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
		label.TextColor3 = Color3.fromRGB(255, 60, 50)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Parent = label
		label.Parent = gui
		gui.Parent = parent.PrimaryPart
	elseif not on and glow then
		glow:Destroy()
		local alert = parent.PrimaryPart and parent.PrimaryPart:FindFirstChild("Alert")
		if alert then
			alert:Destroy()
		end
	end
end

local function spawnBaby(family: Family)
	local def = family.def
	if not def then
		return
	end
	local baby = PapaModels.build(def, { scale = BABY_SCALE, golden = family.golden })
	baby.Name = "WildBaby"
	baby:SetAttribute("Anim", "bounce")
	baby:PivotTo(feetCFrame(family.home * CFrame.new(9, 0, -3), def, BABY_SCALE))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CatchPrompt"
	prompt.ActionText = "Catch"
	prompt.ObjectText = "Baby " .. def.name .. " (" .. Rarity.get(def.rarity).label .. ")"
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = baby.PrimaryPart
	baby.Parent = MapBuilder.papaFolder
	family.baby = baby
	prompt.Triggered:Connect(function(player)
		WildService.catch(player, family)
	end)
end

local function spawnFamily(family: Family)
	if family.parent then
		family.parent:Destroy()
	end
	if family.baby then
		family.baby:Destroy()
	end
	local def = rollDef(family.world)
	if not def then
		return
	end
	family.def = def
	family.golden = random:NextNumber() < 0.05
	local parent = PapaModels.build(def, { scale = PARENT_SCALE, golden = family.golden })
	parent.Name = "WildParent"
	parent:PivotTo(feetCFrame(family.home, def, PARENT_SCALE))
	parent.Parent = folder
	family.parent = parent
	family.thief = nil
	family.returning = false
	family.busy = false
	spawnBaby(family)
end

local function endChase(family: Family)
	local thief = family.thief
	family.thief = nil
	family.returning = true
	setChasing(family, false)
	if thief and thief.Parent and thief:GetAttribute("ChasedBy") then
		thief:SetAttribute("ChasedBy", nil)
	end
end

-- Hold E on a baby.
function WildService.catch(player: Player, family: Family)
	local baby = family.baby
	local def = family.def
	if not baby or not def or family.busy then
		return
	end
	local position = Character.position(player)
	if not position or (position - baby:GetPivot().Position).Magnitude > 14 then
		return
	end
	if CarryService.isCarrying(player) then
		Notify.send(player, "You're already carrying a Papa!", "bad")
		return
	end
	if not PlotService.freeSlot(player) then
		Notify.send(player, "Your base is full. Buy more space!", "bad")
		return
	end
	local owned = PlotService.addPapa(player, def.id, family.golden, true)
	if not owned then
		return
	end
	local slot = owned.slot
	family.busy = true
	family.baby = nil
	local prompt = baby.PrimaryPart and baby.PrimaryPart:FindFirstChild("CatchPrompt")
	if prompt then
		prompt:Destroy()
	end
	baby.Parent = nil
	local started = CarryService.begin(player, baby, {
		kind = "wild",
		timeout = CARRY_TIMEOUT,
		onEnd = function(reason)
			if reason == "delivered" or reason == "timeout" then
				PlotService.setPending(player, slot, false)
				PlotService.setHidden(player, slot, false)
				Notify.send(
					player,
					"You got Baby " .. def.name .. "! It will grow up in your base.",
					"good"
				)
				Remotes.event("Effect"):FireClient(player, { kind = "caught", text = "NEW PAPA!" })
				endChase(family)
				task.delay(RESPAWN_SECONDS, function()
					if family.parent and not family.thief then
						spawnFamily(family)
					end
				end)
			else
				-- caught by the parent (or dropped): the baby runs back home
				PlotService.removePapa(player, slot)
				endChase(family)
				family.busy = false
				spawnBaby(family)
			end
		end,
	})
	if not started then
		PlotService.removePapa(player, slot)
		family.busy = false
		spawnBaby(family)
		return
	end
	family.thief = player
	family.chaseStart = os.clock()
	family.returning = false
	player:SetAttribute("ChasedBy", def.name)
	setChasing(family, true)
	Notify.send(player, "RUN! The big " .. def.name .. " is chasing you!", "bad")
end

local function stepFamily(family: Family, dt: number)
	local parent = family.parent
	local def = family.def
	if not parent or not def or not parent.PrimaryPart then
		return
	end
	local here = parent:GetPivot()
	local feetY = family.home.Position.Y + PapaModels.FOOT_OFFSET * def.scale * PARENT_SCALE
	local target: Vector3? = nil
	local speed = 0
	local thief = family.thief
	if thief then
		local position = Character.position(thief)
		local fromHome = position and (position - family.home.Position).Magnitude or math.huge
		if
			not position
			or not thief.Parent
			or fromHome > LEASH
			or os.clock() - family.chaseStart > CHASE_TIME
		then
			-- escaped: the thief keeps the baby once they reach their base
			if thief.Parent then
				Notify.send(thief, "You escaped! Take the baby to your base.", "good")
			end
			endChase(family)
			return
		end
		local flat = Vector3.new(position.X - here.Position.X, 0, position.Z - here.Position.Z)
		if os.clock() - family.chaseStart < HEAD_START then
			-- glare at the thief, then give chase
			if flat.Magnitude > 0.1 then
				parent:PivotTo(CFrame.lookAt(here.Position, here.Position + flat.Unit))
			end
			return
		end
		target = position
		speed = PARENT_SPEED[def.rarity] or 15
		if flat.Magnitude < CATCH_DISTANCE then
			Notify.send(thief, "The big " .. def.name .. " caught you! The baby ran home.", "bad")
			Remotes.event("Effect"):FireClient(thief, { kind = "busted", text = "CAUGHT!" })
			CarryService.cancel(thief, "cancelled")
			return
		end
	elseif family.returning then
		target = family.home.Position
		speed = RETURN_SPEED
		if
			(Vector3.new(here.Position.X, 0, here.Position.Z) - Vector3.new(target.X, 0, target.Z)).Magnitude
			< 1
		then
			family.returning = false
			parent:PivotTo(feetCFrame(family.home, def, PARENT_SCALE))
			return
		end
	end
	if not target then
		return
	end
	local flat = Vector3.new(target.X - here.Position.X, 0, target.Z - here.Position.Z)
	if flat.Magnitude < 0.05 then
		return
	end
	local stepLength = math.min(speed * dt, flat.Magnitude)
	local nextPos = Vector3.new(here.Position.X, feetY, here.Position.Z) + flat.Unit * stepLength
	-- a little running hop
	local hop = math.abs(math.sin(os.clock() * 12)) * 0.6
	parent:PivotTo(
		CFrame.lookAt(
			nextPos + Vector3.new(0, hop, 0),
			nextPos + Vector3.new(0, hop, 0) + flat.Unit
		)
	)
end

local function addFamily(world: string, position: Vector3, center: Vector3)
	-- the parent faces the middle of the island
	local home = CFrame.lookAt(position, Vector3.new(center.X, position.Y, center.Z))
	local family: Family = {
		world = world,
		home = home,
		parent = nil,
		baby = nil,
		def = nil,
		golden = false,
		thief = nil,
		chaseStart = 0,
		returning = false,
		busy = false,
	}
	table.insert(families, family)
	spawnFamily(family)
end

function WildService.start(_self: any)
	folder = Instance.new("Folder")
	folder.Name = "WildPapas"
	folder.Parent = MapBuilder.root
	-- Hub: four families on the grass between the plaza and the landmarks
	for i = 0, 3 do
		local a = math.rad(11.25 + 22.5 + i * 90)
		addFamily("City", Vector3.new(math.cos(a), 0, math.sin(a)) * 100, Vector3.zero)
	end
	-- Worlds: three families each, away from the arrival gate
	for world, center in Layout.WORLD_CENTERS do
		if world ~= "City" then
			for _, deg in { 200, 270, 340 } do
				local a = math.rad(deg)
				addFamily(world, center + Vector3.new(math.cos(a), 0, math.sin(a)) * 88, center)
			end
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		for _, family in families do
			if family.thief == player then
				endChase(family)
			end
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		for _, family in families do
			if family.thief or family.returning then
				local ok, err = pcall(stepFamily, family, dt)
				if not ok then
					warn("[WildService] " .. tostring(err))
				end
			end
		end
	end)
end

return WildService
