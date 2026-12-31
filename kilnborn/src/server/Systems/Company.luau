--!strict
-- The small one, on the way home. Every player on this part of the story has a
-- Nib of their own; where it is and how warm it is are decided here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Journal = require(Shared.Util.Journal)
local Models = require(Shared.Models)
local Warmth = require(Shared.Util.Warmth)
local WorldDef = require(Shared.WorldDef)
local Creatures = require(script.Parent.Creatures)
local Journey = require(script.Parent.Journey)
local Net = require(script.Parent.Net)
local Place = require(script.Parent.Place)
local Profiles = require(script.Parent.Profiles)
local Vitals = require(script.Parent.Vitals)
local World = require(script.Parent.World)

type Walk = {
	root: Part,
	prompt: ProximityPrompt,
	pos: Vector3,
	face: Vector3,
	warmth: number,
	state: string,
	carried: boolean,
	saidAt: number,
	ambushed: boolean,
	wasCold: boolean,
	from: Vector3, -- where it was found
}

local Company = {}
local QUEST, TICK = "n_small", 0.1
local C = Config.Company
local FLAT = Vector3.new(1, 0, 1)
local Trail = WorldDef.Trail
local GROUND = Models.Creatures.nib.ground
local walks: { [Player]: Walk } = {}
local crying: { [Player]: number } = {} -- which shell it is hiding in
local folder: Folder
local random = Random.new()

local AT_FIRE = {
	{ "It is a small sun. Somebody left it here.", "Is there another one?" },
	{ "My fingers came back.", "Those rolling things did not like me." },
	{ "You are not cold. How are you not cold?", "Can I be not cold too?" },
	{ "There is a house. There is a person in it." },
}
local ON_THE_WAY = {
	"Wait. My legs are short.",
	"What is that? What is that? What is that?",
	"You walk like you know where it is.",
	"The rain is in my hat.",
}
local COLD = { "My edges are going.", "It is getting hard to have hands." }

local function ground(x: number, z: number): Vector3
	return Vector3.new(x, WorldDef.heightAt(x, z) + GROUND, z)
end

local function fire(i: number): Vector3
	return ground(Trail.fires[i][1], Trail.fires[i][2])
end

local function say(player: Player, text: string)
	Net.fire(player, "Say", { who = "Nib", text = text, seconds = 2.2 + #text * 0.045 })
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or not character:GetAttribute("Dressed") then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function setState(walk: Walk, state: string)
	if walk.state ~= state then
		walk.state = state
		walk.root:SetAttribute("State", state)
	end
end

local function setCarried(player: Player, walk: Walk, on: boolean)
	walk.carried = on
	Vitals.burden[player] = if on then C.CarryPace else nil
	walk.prompt.ActionText = if on then "Put it down" else "Pick it up"
	walk.root:SetAttribute("Carried", on)
	if not on then
		walk.pos = ground(walk.pos.X, walk.pos.Z)
	end
end

local function leave(player: Player)
	local walk = walks[player]
	if walk then
		walks[player], Vitals.burden[player] = nil, nil
		walk.root:Destroy()
	end
end

local function come(player: Player, at: Vector3, warmth: number)
	leave(player)
	local root = Instance.new("Part")
	root.Name = "Nib"
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch = true, false, false, false
	root.Transparency, root.Size, root.Position = 1, Vector3.one, at
	root:SetAttribute("Kind", "nib")
	root:SetAttribute("Owner", player.UserId)
	root:SetAttribute("State", "idle")
	root:SetAttribute("Warmth", warmth)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = "Nib", "Pick it up"
	prompt.MaxActivationDistance, prompt.RequiresLineOfSight, prompt.HoldDuration = 9, false, 0.15
	-- a key of its own, so that it never hides somebody to talk to
	prompt.KeyboardKeyCode, prompt.GamepadKeyCode = Enum.KeyCode.C, Enum.KeyCode.DPadRight
	prompt.Parent = root
	local walk: Walk = {
		root = root,
		prompt = prompt,
		pos = at,
		face = Vector3.zAxis,
		warmth = warmth,
		state = "idle",
		carried = false,
		saidAt = os.clock(),
		ambushed = false,
		wasCold = false,
		from = at,
	}
	prompt.Triggered:Connect(function(who)
		if who == player and walks[player] == walk and Net.allow(player, "Carry", 3, 3) then
			if not walk.carried and Vitals.pace[player] then
				Net.fire(player, "Notify", "Climb down first.", "info")
				return
			end
			setCarried(player, walk, not walk.carried)
		end
	end)
	walks[player] = walk
	root.Parent = folder
end

local function walkOn(player: Player, walk: Walk, dt: number, count: number)
	local owner = rootOf(player)
	local now = os.clock()
	if not owner then
		if walk.carried then
			setCarried(player, walk, false)
		end
		setState(walk, "sit")
		return
	end
	local here = owner.Position
	if walk.carried then
		walk.pos = here
		setState(walk, "carried")
	else
		local gap = (here - walk.pos) * FLAT
		if gap.Magnitude > C.Lost then
			setState(walk, "sit")
		elseif gap.Magnitude > C.Follow then
			local step = math.min(gap.Magnitude - C.Follow + 0.2, Warmth.speed(walk.warmth) * dt)
			local to = walk.pos + gap.Unit * step
			if WorldDef.heightAt(to.X, to.Z) < 0.6 then
				-- wet feet are the one thing it will not have
				setState(walk, "sit")
			else
				walk.pos, walk.face = ground(to.X, to.Z), gap.Unit
				setState(walk, "walk")
			end
		else
			walk.face = if gap.Magnitude > 0.5 then gap.Unit else walk.face
			setState(walk, "idle")
		end
	end
	walk.root.CFrame = CFrame.lookAlong(walk.pos, walk.face)

	local nearest = math.huge
	for i in Trail.fires do
		nearest = math.min(nearest, ((fire(i) - walk.pos) * FLAT).Magnitude)
	end
	walk.warmth = Warmth.step(
		walk.warmth,
		{ fire = nearest, owner = (here - walk.pos).Magnitude, carried = walk.carried, dry = count == 0 },
		dt
	)
	walk.root:SetAttribute("Warmth", math.floor(walk.warmth + 0.5))

	if walk.warmth <= 0 then
		-- not the end, only the long way round
		if walk.carried then
			setCarried(player, walk, false)
		end
		walk.pos = if count > 0 then fire(count) + Vector3.new(4, 0, 3) else walk.from
		walk.pos = ground(walk.pos.X, walk.pos.Z)
		walk.warmth, walk.wasCold = C.Revived, false
		Net.fire(
			player,
			"Notify",
			if count > 0
				then "The rain was too much. Somebody has set Nib back by the last fire. Go and fetch it."
				else "The rain was too much. Nib has crept back to the snailhouse. Try it in your arms.",
			"danger"
		)
		return
	elseif walk.warmth < 28 and not walk.wasCold then
		walk.wasCold, walk.saidAt = true, now
		say(player, COLD[random:NextInteger(1, #COLD)])
	elseif walk.warmth > 60 then
		walk.wasCold = false
	end

	-- between the first and the second fire, company of the wrong kind
	if count == 1 and not walk.ambushed then
		local gone = ((walk.pos - fire(1)) * FLAT).Magnitude
		if gone > 42 and nearest > 30 then
			walk.ambushed = true
			local ahead = ((fire(2) - walk.pos) * FLAT).Unit
			for _, side in { -1, 1 } do
				local at = walk.pos + ahead * 26 + Vector3.new(-ahead.Z, 0, ahead.X) * 13 * side
				Creatures.ambush("burrhog", Vector3.new(at.X, 0, at.Z), player)
			end
			say(player, "Something round is coming!")
			walk.saidAt = now
		end
	end

	-- the next fire counts once the small one is warm again
	for i = count + 1, #Trail.fires do
		-- a fire further along counts for the ones that were passed by
		if ((fire(i) - walk.pos) * FLAT).Magnitude < C.FireReach and walk.warmth >= C.Full - 4 then
			local lines = AT_FIRE[i]
			say(player, lines[random:NextInteger(1, #lines)])
			walk.saidAt = now
			if i == #Trail.fires and walk.carried then
				setCarried(player, walk, false) -- home: it wants to walk in by itself
			end
			Journey.record(player, "escort", "nib", i - count)
			return
		end
	end
	if now - walk.saidAt > 17 and nearest > 20 and walk.warmth > 35 then
		walk.saidAt = now
		say(player, ON_THE_WAY[random:NextInteger(1, #ON_THE_WAY)])
	end
end

local function listen(player: Player, shell: number)
	local profile = Profiles.get(player)
	local step = profile and Journal.step(profile, QUEST)
	if not profile or not step or step.kind ~= "listen" then
		Net.fire(player, "Notify", "Slow, deep snoring. And somewhere inside, a clock.", "info")
		return
	elseif crying[player] ~= shell then
		Net.fire(player, "Notify", "Only snoring. The crying comes from further off.", "info")
		return
	end
	local at = Trail.shells[shell]
	come(player, ground(at[1] + 7, at[2] + 5), C.Full)
	say(player, "Are you the rain?")
	task.delay(4.2, function()
		if walks[player] then
			say(player, "You have a shawl. I had a lid.")
		end
	end)
	Net.fire(player, "Notify", "You wind your shawl around it, twice. Follow the old fires home.", "level")
	Journey.record(player, "listen", "nib", 1)
end

function Company.init()
	folder = Instance.new("Folder")
	folder.Name = "Company"
	folder.Parent = workspace
	Players.PlayerRemoving:Connect(function(player)
		leave(player)
		crying[player] = nil
	end)
end

function Company.start()
	if not Place.hasIsland then
		return
	end
	World.waitUntilReady()
	for i, shell in Trail.shells do
		local spot = Instance.new("Part")
		spot.Name = "Shell" .. i
		spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch = true, false, false, false
		spot.Transparency, spot.Size = 1, Vector3.one
		spot.Position = ground(shell[1], shell[2]) + Vector3.yAxis * 3
		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText, prompt.ActionText = "Sleeping snailhouse", "Put your ear to the wall"
		prompt.MaxActivationDistance, prompt.RequiresLineOfSight, prompt.HoldDuration = 14, false, 0.5
		prompt.Triggered:Connect(function(player)
			if Net.allow(player, "Listen", 1, 2) then
				listen(player, i)
			end
		end)
		prompt.Parent = spot
		spot.Parent = folder
	end
	while true do
		local dt = task.wait(TICK)
		for _, player in Players:GetPlayers() do
			local profile = Profiles.get(player)
			local step = profile and Journal.step(profile, QUEST)
			local kind = if step then step.kind else nil
			if kind == "listen" then
				if not crying[player] then
					crying[player] = Trail.crying[random:NextInteger(1, #Trail.crying)]
				end
				player:SetAttribute("Crying", crying[player])
			elseif player:GetAttribute("Crying") then
				player:SetAttribute("Crying", nil)
			end
			if kind == "escort" or (kind == "talk" and walks[player]) then
				local count = if kind == "escort" then (profile :: any).quests[QUEST].count else #Trail.fires
				if not walks[player] then
					-- rejoined halfway: it waited by the last fire
					local at = if count > 0 then fire(count) else fire(1)
					come(player, ground(at.X + 4, at.Z + 3), C.Full)
				end
				local ok, problem = pcall(walkOn, player, walks[player], dt, count)
				if not ok then
					warn(`[Company] {player.Name}: {problem}`)
				end
			elseif walks[player] then
				leave(player)
			end
		end
	end
end

return Company
