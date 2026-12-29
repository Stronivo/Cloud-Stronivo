--!strict
-- Pack, journal, shop shelves and the potter's wheel, all as pages of the Ledger.
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Dialogue = require(Shared.Dialogue)
local Items = require(Shared.Items)
local Quests = require(Shared.Quests)
local Recipes = require(Shared.Recipes)
local Rules = require(Shared.Util.Rules)
local Kit = require(script.Parent.Parent.UI.Kit)
local Ledger = require(script.Parent.Parent.UI.Ledger)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)

local Satchel = {}
local KINDS = { "weapon", "bow", "charm", "consumable", "creature", "resource", "quest", "collectible" }
local LABEL = {
	weapon = "Weapon",
	bow = "Bow",
	charm = "Charm",
	consumable = "Supplies",
	creature = "Treat",
	resource = "Material",
	quest = "Keepsake",
	collectible = "Curio",
}
local FACTION = { loom = "Reed Loom", choir = "Soot Choir", tide = "Tidewrights" }

local function shards(): string
	return if Store.profile then `{Store.profile.shards} shards` else ""
end

local function wearing(id: string): boolean
	local eq = Store.profile and Store.profile.equipped
	return eq ~= nil and (eq.weapon == id or eq.bow == id or eq.charm == id)
end

local function facts(id: string): { string }
	local item, out = Items[id], {}
	if item.damage then
		table.insert(out, `Damage {item.damage}, one strike every {item.cooldown} s`)
	end
	if item.reach then
		table.insert(out, `Reach {item.reach}`)
	end
	if item.armor then
		table.insert(out, `Takes {math.floor(item.armor * 100)}% off every hit`)
	end
	if item.heatWard then
		table.insert(out, `Takes {math.floor(item.heatWard * 100)}% off heat`)
	end
	return out
end

local function owned(filter: ((string) -> boolean)?): { Ledger.Entry }
	local profile = Store.profile
	local list: { Ledger.Entry } = {}
	if not profile then
		return list
	end
	for id, count in profile.inventory do
		if not filter or filter(id) then
			table.insert(list, {
				id = id,
				name = Items[id].name,
				note = if wearing(id) then "In use" else "× " .. count,
				color = Kit.Rarity[Items[id].rarity],
			})
		end
	end
	table.sort(list, function(a, b)
		local ka, kb = table.find(KINDS, Items[a.id].kind) or 9, table.find(KINDS, Items[b.id].kind) or 9
		return if ka ~= kb then ka < kb else a.name < b.name
	end)
	return list
end

local packTab: Ledger.Tab = {
	id = "pack",
	name = "Pack",
	empty = "Nothing in here yet.",
	entries = function()
		return owned(nil)
	end,
	detail = function(id)
		local item = Items[id]
		if not item then
			return nil
		end
		local actions: { Ledger.Action } = {}
		if item.kind == "weapon" or item.kind == "bow" or item.kind == "charm" then
			local on = wearing(id)
			table.insert(actions, {
				label = if not on then "Use this" elseif item.kind == "charm" then "Take off" else "In use",
				primary = true,
				enabled = not on or item.kind == "charm",
				run = function()
					Net.fire("Equip", id)
				end,
			})
		elseif item.heal or item.stamina then
			table.insert(actions, {
				label = "Use one",
				primary = true,
				run = function()
					Net.fire("UseItem", id)
				end,
			})
		end
		return {
			kicker = (LABEL :: any)[item.kind],
			title = item.name,
			body = item.desc,
			facts = facts(id),
			actions = actions,
		}
	end,
}

local journalTab: Ledger.Tab = {
	id = "journal",
	name = "Journal",
	empty = "No work in hand. Somebody always needs something: talk to people.",
	entries = function()
		local profile = Store.profile
		local list: { Ledger.Entry } = {}
		if not profile then
			return list
		end
		for id in profile.quests do
			table.insert(list, {
				id = id,
				name = Quests[id].title,
				note = if profile.tracked == id then "Followed" else Quests[id].category,
				color = if Quests[id].category == "Main" then Kit.Gold else Kit.Rarity[2],
			})
		end
		table.sort(list, function(a, b)
			local mainA, mainB = Quests[a.id].category == "Main", Quests[b.id].category == "Main"
			return if mainA ~= mainB then mainA else a.name < b.name
		end)
		local finished = {}
		for id in profile.done do
			if Quests[id] then
				table.insert(finished, { id = id, name = Quests[id].title, note = "Done", dim = true })
			end
		end
		table.sort(finished, function(a, b)
			return a.name < b.name
		end)
		return table.move(finished, 1, #finished, #list + 1, list)
	end,
	detail = function(id)
		local profile, quest = Store.profile, Quests[id]
		if not profile or not quest then
			return nil
		end
		local state = profile.quests[id]
		local lines = {}
		for i, step in quest.steps do
			if not state or i < state.step then
				table.insert(lines, `<s>{step.text}</s>`)
			elseif i == state.step then
				local count = if step.amount > 1 then `  {state.count} / {step.amount}` else ""
				table.insert(lines, `<b>{step.text}{count}</b>`)
			end
		end
		local reward = `Reward: {quest.xp} xp, {quest.shards} shards`
		for item, count in quest.items or {} do
			reward ..= `, {count} {Items[item].name}`
		end
		table.insert(lines, reward)
		return {
			kicker = if quest.chapter then `Chapter {quest.chapter}` else quest.category,
			title = quest.title,
			body = quest.desc,
			facts = lines,
			actions = if state
				then {
					{
						label = if profile.tracked == id then "Followed" else "Follow",
						primary = true,
						enabled = profile.tracked ~= id,
						run = function()
							Net.fire("TrackQuest", id)
						end,
					},
				}
				else nil,
		}
	end,
}

local trustTab: Ledger.Tab = {
	id = "trust",
	name = "Trust",
	empty = "",
	entries = function()
		local list = {}
		for _, id in { "loom", "choir", "tide" } do
			local value = if Store.profile then Store.profile.reputation[id] or 0 else 0
			table.insert(list, {
				id = id,
				name = (FACTION :: any)[id],
				note = tostring(value),
				color = if value < 0 then Kit.Rust else Kit.Rarity[2],
			})
		end
		return list
	end,
	detail = function(id)
		local value = if Store.profile then Store.profile.reputation[id] or 0 else 0
		local people = {}
		for _, npc in Dialogue do
			if npc.faction == id then
				table.insert(people, `{npc.name}, {npc.title}`)
			end
		end
		table.sort(people)
		local percent = math.floor(math.clamp(value, -50, 50) / 250 * 100 + 0.5)
		return {
			kicker = "Trust " .. value,
			title = (FACTION :: any)[id],
			body = if percent > 0
				then `They sell to you {percent}% cheaper.`
				elseif percent < 0 then `They charge you {-percent}% more.`
				else "They sell to you at the usual price.",
			facts = people,
		}
	end,
}

local function amounts(verb: string, price: number, most: number, run: (number) -> ()): { Ledger.Action }
	local actions: { Ledger.Action } = {}
	for _, count in { 1, 5, 20 } do
		if count == 1 or most >= count then
			table.insert(actions, {
				label = `{verb} {count}  ·  {price * count}`,
				primary = count == 1,
				enabled = most >= count,
				run = function()
					run(count)
				end,
			})
		end
	end
	return actions
end

local function openShop(npc: string)
	local person = Dialogue[npc]
	Ledger.open({
		id = "shop",
		title = person.name,
		note = shards,
		closed = function()
			Net.fire("DialogueChoice", "bye")
		end,
		tabs = {
			{
				id = "buy",
				name = "Buy",
				empty = "The shelves are bare.",
				entries = function()
					local list: { Ledger.Entry } = {}
					for _, id in person.shop or {} do
						local price = if Store.profile
							then Rules.buyPrice(Store.profile, id, person.faction)
							else 0
						table.insert(list, {
							id = id,
							name = Items[id].name,
							note = tostring(price),
							color = Kit.Rarity[Items[id].rarity],
							dim = Store.profile ~= nil and Store.profile.shards < price,
						})
					end
					return list
				end,
				detail = function(id)
					local profile, item = Store.profile, Items[id]
					if not profile or not item then
						return nil
					end
					local price = Rules.buyPrice(profile, id, person.faction)
					local lines = facts(id)
					table.insert(lines, `You have {profile.inventory[id] or 0}`)
					local single = item.kind == "weapon" or item.kind == "bow" or item.kind == "charm"
					local afford = math.floor(profile.shards / price)
					return {
						kicker = (LABEL :: any)[item.kind],
						title = item.name,
						body = item.desc,
						facts = lines,
						actions = amounts(
							"Buy",
							price,
							if single then math.min(1, afford) else afford,
							function(count)
								Net.fire("Buy", id, count)
							end
						),
					}
				end,
			},
			{
				id = "sell",
				name = "Sell",
				empty = "Nothing here anyone would pay for.",
				entries = function()
					return owned(function(id)
						return Rules.sellPrice(id) > 0
					end)
				end,
				detail = function(id)
					local profile, item = Store.profile, Items[id]
					if not profile or not item then
						return nil
					end
					local spare = (profile.inventory[id] or 0) - (if wearing(id) then 1 else 0)
					return {
						kicker = (LABEL :: any)[item.kind],
						title = item.name,
						body = item.desc,
						facts = { `You have {profile.inventory[id] or 0}` },
						actions = amounts("Sell", Rules.sellPrice(id), spare, function(count)
							Net.fire("Sell", id, count)
						end),
					}
				end,
			},
		},
	})
end

local function openBench()
	local byId = {}
	for _, recipe in Recipes do
		byId[recipe.id] = recipe
	end
	Ledger.open({
		id = "bench",
		title = "Potter's wheel",
		note = function()
			return if Store.profile then `Level {Store.profile.level}` else ""
		end,
		tabs = {
			{
				id = "make",
				name = "Make",
				empty = "",
				entries = function()
					local list: { Ledger.Entry } = {}
					for _, recipe in Recipes do
						table.insert(list, {
							id = recipe.id,
							name = Items[recipe.out].name,
							note = "× " .. recipe.count,
							color = Kit.Rarity[Items[recipe.out].rarity],
							dim = not Store.profile or not Rules.canCraft(Store.profile, recipe),
						})
					end
					return list
				end,
				detail = function(id)
					local profile, recipe = Store.profile, byId[id]
					if not profile or not recipe then
						return nil
					end
					local lines = facts(recipe.out)
					local names = {}
					for item in recipe.needs do
						table.insert(names, item)
					end
					table.sort(names)
					for _, item in names do
						local have, need = profile.inventory[item] or 0, recipe.needs[item]
						local text = `{Items[item].name}  {have} / {need}`
						table.insert(lines, if have >= need then `<b>{text}</b>` else text)
					end
					if profile.level < recipe.level then
						table.insert(lines, `Needs level {recipe.level}`)
					end
					return {
						kicker = (LABEL :: any)[Items[recipe.out].kind],
						title = Items[recipe.out].name,
						body = Items[recipe.out].desc,
						facts = lines,
						actions = {
							{
								label = "Make " .. recipe.count,
								primary = true,
								enabled = Rules.canCraft(profile, recipe),
								run = function()
									Net.fire("Craft", id)
								end,
							},
						},
					}
				end,
			},
		},
	})
end

function Satchel.toggle(tab: string)
	if Ledger.current() == "satchel" and Ledger.tab() == tab then
		Ledger.close()
	elseif Ledger.current() == "satchel" then
		Ledger.show(tab)
	elseif not Kit.isModal() then
		Ledger.open({
			id = "satchel",
			title = "Your satchel",
			note = shards,
			tabs = { packTab, journalTab, trustTab },
		}, tab)
	end
end

Satchel.openShop = openShop
Satchel.openBench = openBench

function Satchel.start()
	Ledger.start()
	Store.watch(function()
		Ledger.refresh()
	end)
	local function bind(name: string, tab: string, ...: Enum.KeyCode)
		ContextActionService:BindAction(name, function(_, state)
			if state == Enum.UserInputState.Begin then
				Satchel.toggle(tab)
			end
			return Enum.ContextActionResult.Pass
		end, false, ...)
	end
	bind("OpenPack", "pack", Enum.KeyCode.B, Enum.KeyCode.DPadDown)
	bind("OpenJournal", "journal", Enum.KeyCode.J, Enum.KeyCode.DPadLeft)
end

return Satchel
