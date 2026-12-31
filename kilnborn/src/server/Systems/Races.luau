--!strict
-- Osier's Line. The client only draws it: which ring was passed, and when, is
-- measured here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Riding = require(Shared.Util.Riding)
local Rules = require(Shared.Util.Rules)
local WorldDef = require(Shared.WorldDef)
local Journey = require(script.Parent.Journey)
local Mounts = require(script.Parent.Mounts)
local Net = require(script.Parent.Net)
local Place = require(script.Parent.Place)
local Profiles = require(script.Parent.Profiles)
local World = require(script.Parent.World)

type Run = { next: number, began: number?, last: Vector3?, idle: number }

local Races = {}
local TICK, PATIENCE = 0.05, 90 -- seconds without a ring before the run is over
local Course = WorldDef.Course
local runs: { [Player]: Run } = {}

local function ring(i: number): Vector3
	local r = Course.rings[i]
	return Vector3.new(r[1], r[2], r[3])
end

-- How close the straight way from a to b comes to a point.
local function passed(a: Vector3, b: Vector3, point: Vector3): number
	local way = b - a
	local t = if way.Magnitude < 0.01 then 0 else math.clamp((point - a):Dot(way) / way:Dot(way), 0, 1)
	return (a + way * t - point).Magnitude
end

local function show(player: Player, run: Run?)
	local profile = Profiles.get(player)
	Net.fire(
		player,
		"Race",
		if run then { next = run.next, began = run.began, best = profile and profile.records.line } else nil
	)
end

local function stop(player: Player, why: string?)
	runs[player] = nil
	show(player, nil)
	if why then
		Net.fire(player, "Notify", why, "info")
	end
end

local function finish(player: Player, time: number)
	runs[player] = nil
	local profile = Profiles.get(player)
	if not profile then
		return
	end
	local best = profile.records.line
	local record = best == nil or time < best
	if record then
		profile.records.line = time
	end
	local won: string? = nil
	for _, medal in Course.medals do
		if time <= medal.time then
			won = won or medal.name
			-- each medal pays once, and a better one pays for those below it
			if not profile.done["line_" .. medal.id] then
				profile.done["line_" .. medal.id] = true
				profile.shards += medal.shards
				Net.fire(player, "Notify", `{medal.name} on Osier's Line: +{medal.shards} shards`, "loot")
			end
		end
	end
	Net.fire(player, "Race", { time = time, medal = won, record = record, best = profile.records.line })
	Journey.levels(player, Rules.addXp(profile, 30))
	Journey.record(player, "race", "line", 1)
end

local function step(player: Player, run: Run, now: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local kind = Mounts.riding(player)
	if not root then
		stop(player, nil)
		return
	elseif run.next > 1 and (not kind or Riding.limits(kind).fly == 0) then
		stop(player, "Off the line. The rings will be here.")
		return
	elseif now - run.idle > PATIENCE then
		stop(player, "The wind has forgotten you were racing. Start again at the post.")
		return
	end
	local here = (root :: BasePart).Position
	local before = run.last or here
	run.last = here
	if not kind or passed(before, here, ring(run.next)) > Course.reach then
		return
	end
	run.idle = now
	run.began = run.began or now
	if run.next == #Course.rings then
		finish(player, math.floor((now - run.began :: number) * 100 + 0.5) / 100)
		return
	end
	run.next += 1
	show(player, run)
end

function Races.init()
	Players.PlayerRemoving:Connect(function(player)
		runs[player] = nil
	end)
end

function Races.start()
	if not Place.hasIsland then
		return
	end
	World.waitUntilReady()
	local site = WorldDef.site("highline")
	local x, z = site.x + 18, site.z - 24
	local at = Vector3.new(x, WorldDef.heightAt(x, z), z)
	local post = Instance.new("Part")
	post.Name = "LinePost"
	post.Anchored, post.Material, post.Color = true, Enum.Material.Wood, Color3.fromRGB(126, 90, 64)
	post.Size, post.Position = Vector3.new(0.8, 9, 0.8), at + Vector3.yAxis * 4
	local flag = Instance.new("Part")
	flag.Name = "Flag"
	flag.Anchored, flag.CanCollide, flag.CanQuery = true, false, false
	flag.Material, flag.Color = Enum.Material.Fabric, Color3.fromRGB(196, 74, 44)
	flag.Size, flag.Position = Vector3.new(0.15, 2.2, 3.6), at + Vector3.new(0, 7.2, 1.8)
	flag.Parent = post
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = "Osier's Line", "Fly the rings"
	prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 13, false
	prompt.Triggered:Connect(function(player)
		local profile = Profiles.get(player)
		if not profile or not Net.allow(player, "Line", 1, 2) then
			return
		end
		local flier = false
		for kind in profile.mounts do
			flier = flier or Riding.limits(kind).fly > 0
		end
		if not flier then
			Net.fire(
				player,
				"Notify",
				"You need something with wings first. Vellwings like honey wick.",
				"info"
			)
			return
		end
		runs[player] = { next = 1, began = nil, last = nil, idle = os.clock() }
		show(player, runs[player])
		Net.fire(player, "Notify", "Call your mount. The clock starts at the first ring.", "info")
	end)
	prompt.Parent = post
	post.Parent = workspace
	while true do
		task.wait(TICK)
		local now = os.clock()
		for player, run in table.clone(runs) do
			step(player, run, now)
		end
	end
end

return Races
