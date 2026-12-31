--!strict
-- The fire at the Cooling Bed: sit down and listen. Conversations go on by
-- themselves; standing up is always allowed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Evenings = require(Shared.Evenings)
local WorldDef = require(Shared.WorldDef)
local Net = require(script.Parent.Net)
local Place = require(script.Parent.Place)
local Profiles = require(script.Parent.Profiles)
local Vitals = require(script.Parent.Vitals)
local World = require(script.Parent.World)

local Hearth = {}
local HOME = "n_small" -- before that it is only a fire
local seats: { [Player]: number } = {}
local turn = 0

-- The newest evening this player has not heard yet.
local function pick(profile: any): Evenings.Evening?
	local found: Evenings.Evening? = nil
	for _, evening in Evenings do
		if profile.done[evening.after] and not profile.done["eve_" .. evening.id] then
			found = evening
		end
	end
	return found
end

local function stand(player: Player)
	if not seats[player] then
		return
	end
	seats[player] = nil
	player:SetAttribute("ByFire", nil)
	Net.fire(player, "Say", nil)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = false
	end
	if humanoid then
		humanoid.Sit = false
	end
end

local function sit(player: Player, fire: Vector3)
	local profile, character = Profiles.get(player), player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not profile or not character or not humanoid or not root or humanoid.Health <= 0 or seats[player] then
		return
	elseif Vitals.pace[player] or Vitals.burden[player] then
		return
	elseif not profile.done[HOME] then
		Net.fire(player, "Notify", "Warm. Somebody has been keeping it going for a long time.", "info")
		return
	end
	-- each guest gets a place of their own around the fire
	local taken = 0
	for _ in seats do
		taken += 1
	end
	turn += 1
	local mine = turn
	seats[player] = mine
	local a = math.rad(70 + taken * 42)
	local x, z = fire.X + math.cos(a) * 6.4, fire.Z + math.sin(a) * 6.4
	local at = Vector3.new(x, WorldDef.heightAt(x, z) + 1.75, z)
	character:PivotTo(CFrame.lookAt(at, Vector3.new(fire.X, at.Y, fire.Z)))
	humanoid.Sit = true
	root.Anchored = true
	player:SetAttribute("ByFire", true)

	local function still(): boolean
		return seats[player] == mine and player.Parent == Players and humanoid.Health > 0
	end
	local function pause(seconds: number): boolean
		local limit = os.clock() + seconds
		while os.clock() < limit do
			if not still() then
				return false
			end
			task.wait(0.1)
		end
		return true
	end
	local evening = pick(profile)
	if not pause(3) then
		return
	end
	if evening then
		for _, line in evening.lines do
			local seconds = 1.8 + #line.text * 0.052
			Net.fire(player, "Say", { who = line.who, text = line.text, seconds = seconds })
			if not pause(seconds + 0.5) then
				return
			end
		end
		profile.done["eve_" .. evening.id] = true
		Profiles.changed(player)
	end
	-- not saying anything is noticed too
	if pause(if evening then 11 else 14) then
		local text = if evening
			then evening.quiet
			else "You don't have to talk. The fire does enough of that."
		Net.fire(player, "Say", { who = "Pell", text = text, seconds = 2.4 + #text * 0.052 })
	end
end

function Hearth.init()
	Net.on("StandUp", 3, 3, {}, stand)
	Players.PlayerRemoving:Connect(function(player)
		seats[player] = nil
	end)
end

function Hearth.start()
	if not Place.hasIsland then
		return
	end
	World.waitUntilReady()
	local last = WorldDef.Trail.fires[#WorldDef.Trail.fires]
	local fire = Vector3.new(last[1], WorldDef.heightAt(last[1], last[2]), last[2])
	local spot = Instance.new("Part")
	spot.Name = "HomeFire"
	spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch = true, false, false, false
	spot.Transparency, spot.Size, spot.Position = 1, Vector3.one, fire + Vector3.yAxis * 2.5
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = "The fire", "Sit down"
	prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 9, false
	prompt.Triggered:Connect(function(player)
		if Net.allow(player, "Sit", 1, 2) then
			sit(player, fire)
		end
	end)
	prompt.Parent = spot
	spot.Parent = workspace
end

return Hearth
