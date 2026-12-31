--!strict
-- Conversations. The server decides what is said and which answers exist; the
-- client only sends back the id of an answer it was shown.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Choices = require(Shared.Choices)
local Dialogue = require(Shared.Dialogue)
local Items = require(Shared.Items)
local Journal = require(Shared.Util.Journal)
local Quests = require(Shared.Quests)
local WorldDef = require(Shared.WorldDef)
local Journey = require(script.Parent.Journey)
local Net = require(script.Parent.Net)
local Profiles = require(script.Parent.Profiles)
local Skies = require(script.Parent.Skies)
local World = require(script.Parent.World)

type Option = { id: string, label: string, hint: string?, locked: boolean?, run: (() -> ())? }
type Session = { npc: string, options: { [string]: Option } }

local Talk = {}
local REACH = 24
local FACTION = { loom = "the Reed Loom", choir = "the Soot Choir", tide = "the Tidewrights" }
local sessions: { [Player]: Session } = {}
local spots: { [string]: Vector3 } = {}
local random = Random.new()

local function near(player: Player, npc: string): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and spots[npc] ~= nil and ((root :: BasePart).Position - spots[npc]).Magnitude <= REACH
end

-- The person this player is talking to right now, if still in reach.
function Talk.partner(player: Player): string?
	local session = sessions[player]
	return if session and near(player, session.npc) then session.npc else nil
end

local function close(player: Player)
	if sessions[player] then
		sessions[player] = nil
		Net.fire(player, "Dialogue", nil)
	end
end

local function say(player: Player, npc: string, lines: { string }, options: { Option })
	local byId, shown = {}, {}
	for _, option in options do
		byId[option.id] = option
		table.insert(shown, {
			id = option.id,
			label = option.label,
			hint = option.hint,
			locked = option.locked == true,
		})
	end
	sessions[player] = { npc = npc, options = byId }
	local person = Dialogue[npc]
	Net.fire(player, "Dialogue", {
		npc = npc,
		name = person.name,
		title = person.title,
		lines = lines,
		options = shown,
	})
end

local home: (Player, string, { string }?) -> ()

local function offer(player: Player, npc: string, id: string, before: { string }?)
	local lines = table.clone(before or {})
	for _, line in Dialogue[npc].offers[id] do
		table.insert(lines, line)
	end
	say(player, npc, lines, {
		{
			id = "accept",
			label = "I'll do it.",
			hint = Quests[id].title,
			run = function()
				if
					Journey.accept(player, id)
					and Choices[id]
					and #Journal.waiting(Profiles.get(player) :: any, npc) > 0
				then
					home(player, npc)
				else
					close(player)
				end
			end,
		},
		{
			id = "later",
			label = "Not now.",
			run = function()
				home(player, npc, {})
			end,
		},
	})
end

local function decide(player: Player, npc: string, id: string)
	local profile = Profiles.get(player)
	if not profile then
		return
	end
	local options: { Option } = {}
	for _, choice in Choices[id] do
		local missing = Journal.missingTrust(profile, choice)
		table.insert(options, {
			id = "choice:" .. choice.id,
			label = choice.label,
			locked = missing ~= nil,
			hint = if missing then `Needs more trust from {(FACTION :: any)[missing]}` else nil,
			run = function()
				local state = Profiles.get(player)
				local made = state and Journal.choose(state, id, choice.id)
				if not state or not made then
					return
				end
				Journey.record(player, "talk", npc, 1)
				Journey.trust(player, made.rep)
				Journey.complete(player, id)
				local lines = table.clone(made.reply)
				for _, line in Dialogue[npc].ends[id] or {} do
					table.insert(lines, line)
				end
				say(player, npc, lines, { { id = "bye", label = "Leave." } })
			end,
		})
	end
	table.insert(options, { id = "bye", label = "I need to think." })
	say(player, npc, { Quests[id].steps[#Quests[id].steps].text .. "." }, options)
end

-- Finishes whatever this person was waiting to hear. Returns what they answer.
local function hearOut(player: Player, npc: string): { string }
	local lines = {}
	local profile = Profiles.get(player)
	for _, id in if profile then Journal.waiting(profile, npc) else {} do
		local state, quest = (profile :: any).quests[id], Quests[id]
		if Choices[id] then
			continue
		elseif state.step < #quest.steps then
			for _, line in Dialogue[npc].offers[id] or {} do
				table.insert(lines, line)
			end
			state.step += 1
			state.count = 0
			Journey.record(player, "none", "", 0)
			continue
		end
		local complete, short = Journal.handOver(profile :: any, id)
		if complete then
			state.step += 1
			for _, line in Dialogue[npc].ends[id] or {} do
				table.insert(lines, line)
			end
			Journey.complete(player, id)
		elseif short then
			table.insert(lines, `You are short on {Items[short].name}. Come back when you have it all.`)
			Profiles.changed(player)
		end
	end
	return lines
end

function home(player: Player, npc: string, spoken: { string }?)
	local profile = Profiles.get(player)
	if not profile then
		return
	end
	local person = Dialogue[npc]
	local lines = spoken or hearOut(player, npc)
	for _, id in Journal.waiting(profile, npc) do
		if Choices[id] then
			decide(player, npc, id)
			return
		end
	end
	local offers = Journal.offers(profile, npc)
	-- the story does not wait to be asked, unless it was just put off
	if not spoken and offers[1] and Quests[offers[1]].category == "Main" then
		offer(player, npc, offers[1], lines)
		return
	end
	if #lines == 0 then
		local night = Skies.isNight()
		lines = {
			if night and person.night then person.night else person.idle[random:NextInteger(1, #person.idle)],
		}
	end
	local options: { Option } = {}
	for _, id in offers do
		table.insert(options, {
			id = "ask:" .. id,
			label = Quests[id].title,
			hint = Quests[id].category,
			run = function()
				offer(player, npc, id)
			end,
		})
	end
	if person.shop then
		table.insert(options, { id = "shop", label = "Show me your shelves.", hint = "Trade" })
	end
	table.insert(options, { id = "bye", label = "Goodbye." })
	say(player, npc, lines, options)
end

local function invite(part: BasePart, name: string, action: string, handler: (Player) -> ())
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = name, action
	prompt.MaxActivationDistance = 13
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		if Net.allow(player, "Talk", 2, 3) and Profiles.get(player) then
			handler(player)
		end
	end)
	prompt.Parent = part
end

local function marker(name: string, at: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency, part.Size, part.Position = 1, Vector3.one, at
	part.Parent = workspace
	return part
end

function Talk.init()
	Net.on("DialogueChoice", 5, 5, {
		function(value)
			return type(value) == "string" and #value <= 40
		end,
	}, function(player, id)
		if id == "bye" then
			close(player)
			return
		end
		local session = sessions[player]
		local option = session and session.options[id]
		if not session or not option or option.locked then
			return
		elseif not near(player, session.npc) or not option.run then
			-- "shop" keeps the session open: trade checks who is in reach
			if id ~= "shop" then
				close(player)
			end
			return
		end
		option.run()
	end)
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
	end)
end

function Talk.start()
	World.waitUntilReady()
	local npcs = workspace:WaitForChild("World"):WaitForChild("Npcs")
	for id, person in Dialogue do
		local site = WorldDef.site(person.site)
		local x, z = site.x + person.offset[1], site.z + person.offset[2]
		local at = Vector3.new(x, WorldDef.heightAt(x, z) + 3, z)
		local rig = npcs:FindFirstChild(id)
		local part = rig and rig:FindFirstChild("HumanoidRootPart") or marker(id, at)
		spots[id] = (part :: BasePart).Position
		local greet = person.greet or if rig then "Talk" else "Touch the door"
		invite(part :: BasePart, person.name, greet, function(player)
			local profile = Profiles.get(player)
			if person.after and not (profile and profile.done[person.after]) then
				return
			end
			home(player, id)
		end)
	end
	for i, bench in World.benches do
		invite(
			marker("Bench" .. i, bench + Vector3.new(0, 4, 0)),
			"Potter's wheel",
			"Make something",
			function(player)
				Net.fire(player, "Dialogue", { bench = true })
			end
		)
	end
end

return Talk
