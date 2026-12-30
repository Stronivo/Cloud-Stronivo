--!strict
-- What a player knows: skill points and the field book. The client says which
-- animal it is looking at; whether that teaches anything is decided here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Defs = require(Shared.Creatures)
local Fieldbook = require(Shared.Util.Fieldbook)
local Rules = require(Shared.Util.Rules)
local Skills = require(Shared.Skills)
local Creatures = require(script.Parent.Creatures)
local Journey = require(script.Parent.Journey)
local Mounts = require(script.Parent.Mounts)
local Net = require(script.Parent.Net)
local Profiles = require(script.Parent.Profiles)
local Skies = require(script.Parent.Skies)

local Learning = {}
local REACH = 95 -- the client looks from 80, this leaves room for a moving animal

local function note(player: Player, kind: string, sight: string)
	local profile = Profiles.get(player)
	if not profile or not Fieldbook.note(profile, kind, sight) then
		return
	end
	local rank = Fieldbook.rank(profile, kind)
	local before = if sight == "bond" then 0 else math.min(3, rank)
	Net.fire(
		player,
		"Notify",
		`{Defs[kind].name}, {(Fieldbook.Sights :: any)[sight]}. Field book: {string.lower(
			Fieldbook.Ranks[math.max(1, before, rank)]
		)}`,
		"loot"
	)
	Journey.levels(player, Rules.addXp(profile, Fieldbook.XP * rank))
	Profiles.changed(player)
end

function Learning.init()
	Net.on("SpendSkill", 4, 4, { Net.keyOf(Skills) }, function(player, id)
		local profile = Profiles.get(player)
		if profile and Rules.learn(profile, id) then
			Net.fire(player, "Notify", `{Skills[id].name}, rank {profile.skills[id]}`, "level")
			Profiles.changed(player)
		end
	end)
	Net.on("Watch", 2, 3, { Net.instance("BasePart") }, function(player, part)
		local beast = Creatures.byRoot(part)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not beast or not root or ((root :: BasePart).Position - beast.pos).Magnitude > REACH then
			return
		end
		local sight = Fieldbook.sight(beast.state, Skies.isNight())
		if sight then
			note(player, beast.kind, sight)
		end
	end)
	Creatures.onKilled(function(player, kind)
		note(player, kind, "fall")
	end)
	Mounts.onBond(function(player, kind)
		note(player, kind, "bond")
	end)
end

return Learning
