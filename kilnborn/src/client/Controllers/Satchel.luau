--!strict
-- Pack, journal, shop shelves and the potter's wheel, all as pages of the Ledger.
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Beasts = require(Shared.Creatures)
local Dialogue = require(Shared.Dialogue)
local Fieldbook = require(Shared.Util.Fieldbook)
local Items = require(Shared.Items)
local Lore = require(Shared.Lore)
local ModelBuilder = require(Shared.ModelBuilder)
local Quests = require(Shared.Quests)
local Recipes = require(Shared.Recipes)
local Riding = require(Shared.Util.Riding)
local Rules = require(Shared.Util.Rules)
local Skills = require(Shared.Skills)
local WorldDef = require(Shared.WorldDef)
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

local BRANCHES = { "Exploration", "Combat", "Creatures", "Survival" }
local BRANCH_COLOR = {
	Exploration = Kit.Rarity[2],
	Combat = Kit.Rust,
	Creatures = Kit.Rarity[3],
	Survival = Kit.Gold,
}

local skillsTab: Ledger.Tab = {
	id = "skills",
	name = "Skills",
	empty = "",
	entries = function()
		local profile = Store.profile
		local list = {}
		if not profile then
			return list
		end
		for id, skill in Skills do
			local rank = profile.skills[id] or 0
			table.insert(list, {
				id = id,
				name = skill.name,
				note = `{rank} / {skill.max}`,
				color = (BRANCH_COLOR :: any)[skill.branch],
				dim = rank == 0 and not Rules.canLearn(profile, id),
			})
		end
		-- by branch, and inside a branch each skill after the one it grows from
		local function depth(id: string): number
			local needs = Skills[id].requires
			return if needs then 1 + depth(needs) else 0
		end
		table.sort(list, function(a, b)
			local x, y = Skills[a.id], Skills[b.id]
			if x.branch ~= y.branch then
				return (table.find(BRANCHES, x.branch) or 9) < (table.find(BRANCHES, y.branch) or 9)
			end
			local da, db = depth(a.id), depth(b.id)
			return if da ~= db then da < db else x.name < y.name
		end)
		return list
	end,
	detail = function(id)
		local profile, skill = Store.profile, Skills[id]
		if not profile or not skill then
			return nil
		end
		local rank = profile.skills[id] or 0
		local lines = { `Rank {rank} of {skill.max}` }
		local needs = skill.requires
		if needs and (profile.skills[needs] or 0) == 0 then
			table.insert(lines, `Grows from <b>{Skills[needs].name}</b>`)
		end
		table.insert(
			lines,
			if profile.skillPoints == 1
				then "You have 1 point to spend."
				else `You have {profile.skillPoints} points to spend.`
		)
		return {
			kicker = skill.branch,
			title = skill.name,
			body = skill.desc,
			facts = lines,
			actions = {
				{
					label = if rank >= skill.max
						then "Mastered"
						elseif rank > 0 then "Learn more"
						else "Learn",
					primary = true,
					enabled = Rules.canLearn(profile, id),
					run = function()
						Net.fire("SpendSkill", id)
					end,
				},
			},
		}
	end,
}

-- The animal itself, turned a little, on a paper ground.
local function portrait(kind: string): GuiObject?
	local pieces = ModelBuilder.meshes(kind)
	if not pieces then
		return nil
	end
	local view: ViewportFrame = Kit.make("ViewportFrame", {
		Size = UDim2.new(1, -10, 0, 170),
		BackgroundColor3 = Kit.Shade,
		Ambient = Color3.fromRGB(190, 180, 168),
		LightColor = Color3.fromRGB(255, 236, 206),
		LightDirection = Vector3.new(-0.5, -0.8, 0.7),
	}, { Kit.round(6) })
	local model = Instance.new("Model")
	for _, piece in pieces do
		piece.part.CFrame = piece.offset
		piece.part.Anchored = true
		piece.part.Parent = model
	end
	model.Parent = view
	local middle, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 26
	local tall = math.max(size.Y, math.max(size.X, size.Z) * 0.46)
	local away = tall / 2 / math.tan(math.rad(13)) * 1.02 + math.max(size.X, size.Z) * 0.25
	camera.CFrame =
		CFrame.lookAt(middle.Position + Vector3.new(0.62, 0.24, -0.75).Unit * away, middle.Position)
	camera.Parent = view
	view.CurrentCamera = camera
	return view
end

local function regionName(id: string): string
	for _, region in WorldDef.Regions do
		if region.id == id then
			return region.name
		end
	end
	return id
end

local beastsTab: Ledger.Tab = {
	id = "beasts",
	name = "Beasts",
	empty = "Look at something alive for a moment. Pell will want to hear about it.",
	entries = function()
		local profile = Store.profile
		local list = {}
		if not profile then
			return list
		end
		for id, def in Beasts do
			local rank = Fieldbook.rank(profile, id)
			table.insert(list, {
				id = id,
				name = if rank > 0 then def.name else "Not met yet",
				note = if rank > 0 then Fieldbook.Ranks[rank] else "",
				color = if rank > 0 then Kit.Rarity[rank + 1] else Kit.Line,
				dim = rank == 0,
			})
		end
		table.sort(list, function(a, b)
			local ra, rb = Beasts[a.id].region, Beasts[b.id].region
			return if a.dim ~= b.dim
				then not a.dim
				elseif ra ~= rb then ra < rb
				else Beasts[a.id].name < Beasts[b.id].name
		end)
		return list
	end,
	detail = function(id)
		local profile, def = Store.profile, Beasts[id]
		if not profile or not def then
			return nil
		end
		local rank = Fieldbook.rank(profile, id)
		if rank == 0 then
			return {
				kicker = regionName(def.region),
				title = "Not met yet",
				body = "Keep it in view for a moment and it will find its way into the book.",
			}
		end
		local lines = {}
		if rank >= 2 then
			table.insert(lines, Lore[id].known)
		end
		if rank >= 3 then
			table.insert(lines, `<i>{Lore[id].understood}</i>`)
		else
			table.insert(lines, "Watch it do something else to learn more.")
		end
		local seen = {}
		for sight in profile.lore[id] do
			table.insert(seen, (Fieldbook.Sights :: any)[sight])
		end
		table.sort(seen)
		table.insert(lines, `<b>Seen {table.concat(seen, ", ")}</b>`)
		local trust = profile.mounts[id]
		if trust then
			local level, share = Riding.bond(trust)
			table.insert(
				lines,
				`<b>Bond {level} of {Riding.TopBond}</b>`
					.. (if level < Riding.TopBond then `, {math.floor(share * 100)}% to the next` else "")
			)
			for i = 2, level do
				table.insert(lines, Riding.Gifts[i])
			end
		end
		return {
			kicker = regionName(def.region),
			title = def.name,
			body = def.note,
			facts = lines,
			picture = function()
				return portrait(id)
			end,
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
			tabs = { packTab, journalTab, skillsTab, beastsTab, trustTab },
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
	bind("OpenSkills", "skills", Enum.KeyCode.L)
	bind("OpenBeasts", "beasts", Enum.KeyCode.N)
end

return Satchel
