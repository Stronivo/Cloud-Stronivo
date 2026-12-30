--!strict
-- One prompt that jumps to whatever can be gathered nearby. The server checks
-- distance, rest time and quests again before anything is given.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared.Items)
local Settlements = require(Shared.Settlements)
local Net = require(script.Parent.Parent.Net)
local Sound = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)

local Gather = {}
local VERB = { reed = "Cut", glass_shard = "Break off", clinker = "Chip off", salt_crust = "Scrape" }
local nodes: { [Model]: boolean } = {}
local resting: { [number]: number } = {}
local target = 0

local function fade(model: Model, amount: number)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = amount
		elseif part:IsA("Light") then
			part.Enabled = amount < 1
		end
	end
end

local function available(model: Model): boolean
	local find = model:GetAttribute("Find")
	if type(find) == "string" then
		return Store.profile ~= nil and Settlements.canFind(Store.profile, find)
	end
	return os.clock() >= (resting[model:GetAttribute("Node") :: number] or 0)
end

local function redraw(model: Model)
	if model:GetAttribute("Find") then
		fade(model, if available(model) then 0 else 1)
	else
		fade(model, if available(model) then 0 else 0.55)
	end
end

function Gather.start()
	local anchor = Instance.new("Part")
	anchor.Name = "GatherPrompt"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency, anchor.Size = 1, Vector3.one
	anchor.Parent = workspace
	local prompt = Instance.new("ProximityPrompt")
	prompt.HoldDuration = 0.35
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function()
		if target > 0 then
			Net.fire("Gather", target)
		end
	end)

	local function add(model: Instance)
		if model:IsA("Model") then
			nodes[model] = true
			redraw(model)
			-- parts can stream in after their model
			model.DescendantAdded:Connect(function()
				task.defer(redraw, model)
			end)
		end
	end
	CollectionService:GetInstanceAddedSignal("Gather"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Gather"):Connect(function(model)
		nodes[model :: Model] = nil
	end)
	for _, model in CollectionService:GetTagged("Gather") do
		add(model)
	end
	Store.watch(function()
		for model in nodes do
			if model:GetAttribute("Find") then
				redraw(model)
			end
		end
	end)
	Net.on("Picked", function(index: number, seconds: number)
		resting[index] = os.clock() + seconds
		Sound.play("grass", { volume = 1.1 })
		for model in nodes do
			if model:GetAttribute("Node") == index then
				redraw(model)
				task.delay(seconds + 0.1, function()
					if nodes[model] then
						redraw(model)
					end
				end)
			end
		end
	end)

	while true do
		task.wait(0.15)
		local character = Players.LocalPlayer.Character
		local best, bestGap = nil, math.huge
		if character then
			local here = character:GetPivot().Position
			for model in nodes do
				local at = model.WorldPivot.Position
				local gap = (at - here).Magnitude
				if
					gap < bestGap
					and gap <= (model:GetAttribute("Reach") :: number) + 3
					and available(model)
				then
					best, bestGap = model, gap
				end
			end
		end
		if best then
			local item = best:GetAttribute("Item") :: string
			target = best:GetAttribute("Node") :: number
			anchor.Position = best.WorldPivot.Position + Vector3.new(0, 2.5, 0)
			prompt.ObjectText = Items[item].name
			prompt.ActionText = (VERB :: any)[item] or "Pick up"
			prompt.MaxActivationDistance = (best:GetAttribute("Reach") :: number) + 4
		else
			target = 0
		end
		prompt.Enabled = best ~= nil
	end
end

return Gather
