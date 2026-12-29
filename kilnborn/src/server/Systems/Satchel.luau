--!strict
-- Gathering, crafting, trade and everything done with things in the pack.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Dialogue = require(Shared.Dialogue)
local Items = require(Shared.Items)
local Recipes = require(Shared.Recipes)
local Rules = require(Shared.Util.Rules)
local Settlements = require(Shared.Settlements)
local Avatar = require(script.Parent.Avatar)
local Journey = require(script.Parent.Journey)
local Net = require(script.Parent.Net)
local Profiles = require(script.Parent.Profiles)
local Talk = require(script.Parent.Talk)
local Vitals = require(script.Parent.Vitals)
local World = require(script.Parent.World)

local Satchel = {}
local E = Config.Economy
local picked: { [Player]: { [number]: number } } = {}
local random = Random.new()
local recipes: { [string]: Recipes.Recipe } = {}

local function tell(player: Player, text: string, kind: string)
	Net.fire(player, "Notify", text, kind)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then root else nil
end

local function gather(player: Player, index: number)
	local profile, root, node = Profiles.get(player), rootOf(player), World.nodes[index]
	local mine = picked[player]
	if not profile or not root or not node or not mine then
		return
	end
	if (root.Position - node.at).Magnitude > node.reach + 5 then
		return
	end
	if node.find then
		if not Settlements.canFind(profile, node.find) then
			return
		end
		profile.done["find_" .. node.find] = true
		Rules.give(profile, node.item, 1)
		tell(player, `{Items[node.item].name}. {Items[node.item].desc}`, "level")
		Journey.record(player, "collect", node.item, 1)
		return
	end
	local now = os.clock()
	if now < (mine[index] or 0) then
		return
	end
	mine[index] = now + E.NodeRest
	local count = node.amount
	if random:NextNumber() < Rules.skill(profile, "keen_eye") then
		count *= 2
	end
	Rules.give(profile, node.item, count)
	Net.fire(player, "Picked", index, E.NodeRest)
	tell(player, `{count} {Items[node.item].name}`, "loot")
	Journey.levels(player, Rules.addXp(profile, E.GatherXp))
	Journey.record(player, "collect", node.item, count)
end

local function atBench(root: BasePart): boolean
	for _, bench in World.benches do
		if (root.Position - bench).Magnitude <= E.BenchReach then
			return true
		end
	end
	return false
end

local function craft(player: Player, id: string)
	local profile, root, recipe = Profiles.get(player), rootOf(player), recipes[id]
	if not profile or not root or not atBench(root) or not Rules.canCraft(profile, recipe) then
		return
	end
	local spared = random:NextNumber() < Rules.skill(profile, "waste_not")
	if not spared then
		for item, need in recipe.needs do
			Rules.take(profile, item, need)
		end
	end
	Rules.give(profile, recipe.out, recipe.count)
	tell(
		player,
		`{recipe.count} {Items[recipe.out].name}` .. (if spared then ", and nothing wasted" else ""),
		"loot"
	)
	Journey.levels(player, Rules.addXp(profile, E.CraftXp))
	Journey.record(player, "craft", recipe.out, 1)
end

local function buy(player: Player, id: string, count: number)
	local profile, npc = Profiles.get(player), Talk.partner(player)
	local shop = npc and Dialogue[npc].shop
	if not profile or not npc or not shop or not table.find(shop, id) then
		return
	end
	local cost = Rules.buyPrice(profile, id, Dialogue[npc].faction) * count
	if profile.shards < cost then
		tell(player, `That is {cost} shards. You have {profile.shards}.`, "info")
		return
	end
	profile.shards -= cost
	Rules.give(profile, id, count)
	tell(player, `{count} {Items[id].name} for {cost} shards`, "loot")
	Journey.record(player, "collect", id, count)
end

local function sell(player: Player, id: string, count: number)
	local profile, npc = Profiles.get(player), Talk.partner(player)
	local price = Rules.sellPrice(id)
	if not profile or not npc or not Dialogue[npc].shop or price <= 0 then
		return
	end
	local eq = profile.equipped
	if (eq.weapon == id or eq.bow == id or eq.charm == id) and not Rules.has(profile, id, count + 1) then
		tell(player, "Take it off before you sell it.", "info")
		return
	end
	if Rules.take(profile, id, count) then
		profile.shards += price * count
		tell(player, `Sold {count} {Items[id].name} for {price * count} shards`, "loot")
		Profiles.changed(player)
	end
end

local function equip(player: Player, id: string)
	local profile, item = Profiles.get(player), Items[id]
	if not profile or not Rules.has(profile, id, 1) then
		return
	end
	local eq = profile.equipped
	if item.kind == "weapon" then
		eq.weapon = id
	elseif item.kind == "bow" then
		eq.bow = id
	elseif item.kind == "charm" then
		eq.charm = if eq.charm == id then "" else id
	else
		return
	end
	Avatar.dress(player)
	Profiles.changed(player)
end

local function use(player: Player, id: string)
	local profile, item = Profiles.get(player), Items[id]
	if
		not profile
		or not rootOf(player)
		or not (item.heal or item.stamina)
		or not Rules.has(profile, id, 1)
	then
		return
	end
	if not Vitals.restore(player, item.heal or 0, item.stamina or 0) then
		tell(player, "You do not need that yet.", "info")
		return
	end
	Rules.take(profile, id, 1)
	Profiles.changed(player)
end

function Satchel.init()
	for _, recipe in Recipes do
		recipes[recipe.id] = recipe
	end
	local item, amount = Net.keyOf(Items), Net.integer(1, 99)
	Net.on("Gather", 5, 6, { Net.integer(1, 5000) }, gather)
	Net.on("Craft", 5, 5, { Net.keyOf(recipes) }, craft)
	Net.on("Buy", 5, 5, { item, amount }, buy)
	Net.on("Sell", 5, 5, { item, amount }, sell)
	Net.on("Equip", 4, 4, { item }, equip)
	Net.on("UseItem", 2, 2, { item }, use)
	Profiles.onLoaded(function(player)
		picked[player] = {}
	end)
	Players.PlayerRemoving:Connect(function(player)
		picked[player] = nil
	end)
end

return Satchel
