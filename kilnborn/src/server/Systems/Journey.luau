--!strict
-- Quest progress on the server. Fights, taming, gathering and crafting report
-- here; this file moves quests on, pays rewards and tells the player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage.Shared
local Items = require(Shared.Items)
local Journal = require(Shared.Util.Journal)
local Quests = require(Shared.Quests)
local Rules = require(Shared.Util.Rules)
local WorldDef = require(Shared.WorldDef)
local Net = require(script.Parent.Net)
local Profiles = require(script.Parent.Profiles)

local Journey = {}
local FACTION = { loom = "Reed Loom", choir = "Soot Choir", tide = "Tidewrights" }

local function tell(player: Player, text: string, kind: string)
	Net.fire(player, "Notify", text, kind)
end

function Journey.levels(player: Player, gained: number)
	local profile = Profiles.get(player)
	if profile and gained > 0 then
		tell(
			player,
			`Level {profile.level}. You have a skill point to spend. It waits in your satchel.`,
			"level"
		)
	end
end

function Journey.trust(player: Player, changes: { [string]: number }?)
	for faction, amount in changes or {} do
		local sign = if amount > 0 then "+" else ""
		tell(
			player,
			`{(FACTION :: any)[faction]} trust {sign}{amount}`,
			if amount > 0 then "level" else "danger"
		)
	end
end

function Journey.complete(player: Player, id: string)
	local profile = Profiles.get(player)
	if not profile or not Rules.questFinished(profile, id) then
		return
	end
	local quest = Quests[id]
	local gained = Journal.finish(profile, id)
	local parts = { `+{quest.xp} xp`, `+{quest.shards} shards` }
	for item, count in quest.items or {} do
		table.insert(parts, `{count} {Items[item].name}`)
	end
	tell(player, `{quest.title}: complete`, "level")
	tell(player, table.concat(parts, "  ·  "), "loot")
	Journey.trust(player, quest.rep)
	Journey.levels(player, gained)
	Profiles.changed(player)
end

-- Quests that end without a conversation finish on the spot.
local function review(player: Player, moved: { string })
	local profile = Profiles.get(player)
	if not profile then
		return
	end
	for _, id in moved do
		if Rules.questFinished(profile, id) then
			Journey.complete(player, id)
		else
			local step = Journal.step(profile, id)
			if step then
				tell(player, step.text, "info")
			end
		end
	end
end

function Journey.record(player: Player, kind: string, target: string, amount: number)
	local profile = Profiles.get(player)
	if not profile then
		return
	end
	-- gathered things are already in the pack, where `settle` counts them
	local moved = if kind == "collect" then {} else Rules.progress(profile, kind, target, amount)
	for _, id in Journal.settle(profile) do
		if not table.find(moved, id) then
			table.insert(moved, id)
		end
	end
	review(player, moved)
	Profiles.changed(player)
end

function Journey.accept(player: Player, id: string): boolean
	local profile = Profiles.get(player)
	if not profile or not Journal.start(profile, id) then
		return false
	end
	for item, count in Quests[id].gives or {} do
		tell(player, `{count} {Items[item].name}`, "loot")
	end
	if Rules.questFinished(profile, id) then
		Journey.complete(player, id)
	end
	Profiles.changed(player)
	return true
end

local function lookAround(player: Player)
	local profile = Profiles.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not profile or not character or not character:GetAttribute("Dressed") or not root then
		return
	end
	local day = math.floor(os.time() / 86400)
	if profile.dailyDay ~= day then
		Journal.newDay(profile, day)
		Profiles.changed(player)
	end
	local here = (root :: BasePart).Position
	local arrived: { [string]: boolean } = {}
	for id in profile.quests do
		local step = Journal.step(profile, id)
		if step and step.kind == "visit" then
			local site = WorldDef.site(step.target)
			local near = (here.X - site.x) ^ 2 + (here.Z - site.z) ^ 2 < site.r ^ 2
			if near and math.abs(here.Y - site.h) < 60 then
				arrived[step.target] = true
			end
		end
	end
	for site in arrived do
		Journey.record(player, "visit", site, 1)
	end
end

function Journey.init()
	Net.on("TrackQuest", 4, 4, { Net.keyOf(Quests) }, function(player, id)
		local profile = Profiles.get(player)
		if profile and profile.quests[id] then
			profile.tracked = id
			Profiles.changed(player)
		end
	end)
	Profiles.onLoaded(function(player, profile)
		Journal.newDay(profile, math.floor(os.time() / 86400))
		Journal.start(profile, "c1_wake")
		Profiles.changed(player)
	end)
end

function Journey.start()
	while true do
		task.wait(0.5)
		for _, player in Players:GetPlayers() do
			local ok, err = pcall(lookAround, player)
			if not ok then
				warn(`[Journey] {player.Name}: {err}`)
			end
		end
	end
end

return Journey
