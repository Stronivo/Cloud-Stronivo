--!strict
-- What the island sounds like where you stand: beds for the weather and the
-- region, the nearest fires and falls, footsteps, and the music.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldDef = require(ReplicatedStorage:WaitForChild("Shared").WorldDef)
local Net = require(script.Parent.Parent.Net)
local Now = require(script.Parent.Parent.Now)
local Sound = require(script.Parent.Parent.Sound)
local Weather = require(script.Parent.Weather)

local Sounds = {}
local TICK = 0.1
local SOURCES = 5 -- fires and falls heard at once
local FIGHT = 9 -- seconds the drums go on after the last blow
local QUIET = { 45, 100 } -- seconds between tunes
local TUNE = 130 -- longest a tune plays
local FADE = 3.5
local player = Players.LocalPlayer
local lastBlow = -math.huge

local GREEN = { paperwood = 1, stacks = 0.6, slagmarch = 0.12, greatkiln = 0, saltmirror = 0.4 }
local WINDY = { paperwood = 0.35, stacks = 1, slagmarch = 0.5, greatkiln = 0.8, saltmirror = 0.6 }

local M = Enum.Material
local STEPS: { [Enum.Material]: string } = {
	[M.Grass] = "grass",
	[M.LeafyGrass] = "grass",
	[M.Ground] = "sand",
	[M.Mud] = "sand",
	[M.Sand] = "sand",
	[M.Salt] = "sand",
	[M.Snow] = "sand",
	[M.Wood] = "wood",
	[M.WoodPlanks] = "wood",
	[M.Fabric] = "wood",
}

-- The nearest places of a kind each get a loop of their own.
type Source = { loop: Sound.Loop, seen: boolean }
local sources: { [Instance]: Source } = {}
local function tend(ear: Vector3)
	local near: { { what: Instance, gap: number, at: Vector3, name: string, reach: number } } = {}
	local function consider(what: Instance, at: Vector3, name: string, reach: number)
		local gap = (at - ear).Magnitude
		if gap < reach then
			table.insert(near, { what = what, gap = gap / reach, at = at, name = name, reach = reach })
		end
	end
	for _, hearth in CollectionService:GetTagged("Hearth") do
		if hearth:IsA("BasePart") then
			consider(hearth, hearth.Position, "fire", 90)
		end
	end
	for _, fall in CollectionService:GetTagged("Fall") do
		local lip, foot = fall:GetAttribute("Lip"), fall:GetAttribute("Foot")
		if typeof(lip) == "Vector3" and typeof(foot) == "Vector3" then
			-- as if the sound came from the closest point of the water
			local y = math.clamp(ear.Y, math.min(foot.Y, lip.Y), lip.Y)
			local at = foot:Lerp(lip, (y - foot.Y) / math.max(1, lip.Y - foot.Y))
			consider(fall, at, "falls", 300)
		end
	end
	table.sort(near, function(a, b)
		return a.gap < b.gap
	end)
	for _, source in sources do
		source.seen = false
	end
	for i = 1, math.min(SOURCES, #near) do
		local each = near[i]
		local source = sources[each.what]
		if not source then
			source = { loop = Sound.source(each.name, each.at, each.reach), seen = true }
			source.loop.set(if each.name == "falls" then 1.1 else 1.4)
			sources[each.what] = source
		end
		source.seen = true
	end
	for what, source in sources do
		if not source.seen then
			source.loop.stop()
			sources[what] = nil
		end
	end
end

local function hush()
	-- Roblox's own character sounds would double these
	local scripts = player:WaitForChild("PlayerScripts")
	local old = scripts:WaitForChild("RbxCharacterSounds", 10)
	if old then
		old:Destroy()
	end
	local function strip(character: Model)
		for _, thing in character:GetDescendants() do
			if thing:IsA("Sound") then
				thing:Destroy()
			end
		end
	end
	for _, other in Players:GetPlayers() do
		if other.Character then
			strip(other.Character)
		end
	end
end

local travelled, airborne = 0, false
local function walk(dt: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local state = humanoid:GetState()
	local clip = STEPS[humanoid.FloorMaterial] or "stone"
	local feet = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2
	local swimming = state == Enum.HumanoidStateType.Swimming
	if swimming or feet < -0.4 then
		clip = "puddle"
	end
	if humanoid.FloorMaterial == M.Air and not swimming then
		airborne = true
		return
	end
	if airborne then
		airborne = false
		travelled = 0
		Sound.play(clip, { volume = 1.3, pitch = 0.82 })
		return
	end
	if state == Enum.HumanoidStateType.Physics or speed < 2 then
		return -- riding, or standing
	end
	travelled += speed * dt
	if travelled > (if swimming then 13 elseif speed > 20 then 9.4 else 7) then
		travelled = 0
		Sound.play(clip, { volume = if speed > 20 then 0.95 else 0.62 })
	end
end

local tune: { name: string, loop: Sound.Loop, volume: number, goal: number, ends: number }? = nil
local fading: { { loop: Sound.Loop, volume: number } } = {}
local nextTune = 0
local function score(dt: number)
	local now = os.clock()
	local fighting = now - lastBlow < FIGHT
	local want: string? = nil
	if Now.still or Now.inYard() then
		want = "dusk"
	elseif fighting then
		want = "drums"
	elseif tune and tune.name ~= "drums" and now < tune.ends then
		want = tune.name
	elseif now > nextTune then
		local h = Now.hour
		want = if h < 4.5 or h > 19.5
			then "night"
			elseif h < 9 then "dawn"
			elseif h < 16.5 then "day"
			else "dusk"
	end
	if (tune and tune.name) ~= want then
		if tune then
			table.insert(fading, { loop = tune.loop, volume = tune.volume })
			nextTune = now + math.random(QUIET[1], QUIET[2])
			tune = nil
		end
		if want then
			tune = {
				name = want,
				loop = Sound.tune(want),
				volume = 0,
				goal = if want == "drums" then 0.8 elseif want == "night" then 0.7 else 0.9,
				ends = now + TUNE,
			}
		end
	end
	if tune then
		tune.volume += math.clamp(tune.goal - tune.volume, -dt / FADE, dt / FADE)
		tune.loop.set(math.max(tune.volume, 0.003))
	end
	for i = #fading, 1, -1 do
		local old = fading[i]
		old.volume -= dt / FADE
		if old.volume <= 0 then
			old.loop.stop()
			table.remove(fading, i)
		else
			old.loop.set(old.volume)
		end
	end
end

function Sounds.start()
	task.spawn(hush)
	Net.on("Hit", function()
		lastBlow = os.clock()
	end)
	local beds: { [string]: Sound.Loop } = {}
	local level: { [string]: number } = {}
	for _, name in { "rain", "wind", "birds", "insects", "surf", "lava", "quake" } do
		beds[name], level[name] = Sound.bed(name), 0
	end
	local slow = 0
	while true do
		local dt = task.wait(TICK)
		local camera = workspace.CurrentCamera
		if not camera then
			continue
		end
		local eye, w = camera.CFrame.Position, Now.weather
		local region = WorldDef.regionAt(eye.X, eye.Z)
		local green, windy = GREEN[region] or 0.3, WINDY[region] or 0.5
		local dry = 1 - w.rain
		local edge = math.max(math.abs(eye.X), math.abs(eye.Z))
		local crater = math.sqrt((eye.X - 420) ^ 2 + (eye.Z + 620) ^ 2)
		local close = math.clamp(1.1 - crater / 1300, 0, 1)
		local goals = {
			rain = w.rain * (if Weather.covered then 0.75 else 1.5),
			wind = (0.15 + w.wind * 0.8) * windy
				+ math.clamp((eye.Y - 120) / 260, 0, 0.6)
				+ Now.rush ^ 2 * 2.6,
			birds = green * dry * (1 - Now.night) * 0.9,
			insects = green * dry * Now.night,
			surf = if region == "saltmirror" or edge > 860
				then math.clamp(1 - (eye.Y - 6) / 90, 0, 1) * 0.55
				else 0,
			lava = if region == "slagmarch" or region == "greatkiln"
				then math.clamp(1 - WorldDef.lavaDistance(eye.X, eye.Z) / 120, 0, 1) * 0.8
				else 0,
			quake = Now.eruption * close * 1.5,
		}
		if Now.inYard() or (Now.still and workspace:GetAttribute("Place") == "lobby") then
			goals = { rain = 0, wind = 0.45, birds = 0.4, insects = 0.15, surf = 0, lava = 0, quake = 0 }
		end
		for name, bed in beds do
			local quick = if name == "wind" and Now.rush > 0 then dt * 2 else dt / 2
			level[name] += math.clamp(goals[name] - level[name], -quick, quick)
			bed.set(level[name])
		end
		Sound.underwater(eye.Y < -0.5 and WorldDef.heightAt(eye.X, eye.Z) < eye.Y)
		if not Now.still then
			walk(dt)
		end
		score(dt)
		slow -= dt
		if slow <= 0 then
			slow = 0.5
			tend(eye)
		end
	end
end

return Sounds
