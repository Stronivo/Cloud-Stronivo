--!strict
-- Spawns players as fired-clay people and applies the look saved in their profile.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Figure = require(Shared.Figure)
local LobbyDef = require(Shared.LobbyDef)
local ModelBuilder = require(Shared.ModelBuilder)
local ProfileData = require(Shared.Util.ProfileData)
local WorldDef = require(Shared.WorldDef)
local Net = require(script.Parent.Net)
local Place = require(script.Parent.Place)
local Profiles = require(script.Parent.Profiles)
local World = require(script.Parent.World)

local Avatar = {}
local RESPAWN = 4
local HAVENS = { "coolingbed", "hearthloom", "clinkerrest", "highline", "hullhaven" }
local entered: { [Player]: boolean } = {}
local vista: Part -- the land streams around it for players in the menu
local spawning: { [Player]: boolean } = {}
local arrivals = 0

-- Nearest haven in a land the player has already reached.
function Avatar.haven(player: Player, from: Vector3?): Vector3
	local profile = Profiles.get(player)
	local best, bestDistance = WorldDef.site("coolingbed"), math.huge
	if from and profile then
		for _, id in HAVENS do
			local site = WorldDef.site(id)
			local d = (Vector3.new(site.x, 0, site.z) - Vector3.new(from.X, 0, from.Z)).Magnitude
			if d < bestDistance and (profile.regions[site.region] or id == "coolingbed") then
				best, bestDistance = site, d
			end
		end
	end
	local angle = math.random() * math.pi * 2
	local x, z = best.x + math.cos(angle) * 9, best.z + 12 + math.sin(angle) * 5
	return Vector3.new(x, WorldDef.heightAt(x, z) + 4, z)
end

-- Somewhere free in the Waiting Yard, facing the squares.
function Avatar.yard(): Vector3
	arrivals += 1
	return Vector3.new(LobbyDef.arrival(arrivals))
end

function Avatar.dress(player: Player)
	local profile, character = Profiles.get(player), player.Character
	if profile and character then
		ModelBuilder.dress(character, Figure.style(profile.look), {
			profile.equipped.weapon,
			profile.equipped.bow,
		})
	end
end

function Avatar.spawn(player: Player, from: Vector3?)
	if spawning[player] or not Profiles.get(player) then
		return
	end
	spawning[player] = true
	local spot: Vector3
	if Place.onIsland(player) then
		World.waitUntilReady()
		spot = Avatar.haven(player, from)
	else
		while not workspace:GetAttribute("LobbyReady") do
			task.wait(0.1)
		end
		spot = Avatar.yard()
	end
	pcall(function()
		player:RequestStreamAroundAsync(spot, 8)
	end)
	local ok, err = pcall(function()
		player:LoadCharacterWithHumanoidDescriptionAsync(Figure.description())
	end)
	spawning[player] = nil
	if not ok then
		warn(`[Avatar] spawn failed for {player.UserId}: {err}`)
		return
	end
	player.ReplicationFocus = nil
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid then
		return
	end
	-- Vitals owns health; the stock regeneration script would fight it.
	local regen = character:FindFirstChild("Health")
	if regen then
		regen:Destroy()
	end
	humanoid.BreakJointsOnDeath = false
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	Avatar.dress(player)
	character:PivotTo(CFrame.new(spot))
	humanoid.Died:Once(function()
		local fell = character:GetPivot().Position
		Net.fire(player, "Notify", "You cracked. Someone will carry you home.", "danger")
		task.wait(RESPAWN)
		if player.Parent == Players then
			Avatar.spawn(player, fell)
		end
	end)
	character:SetAttribute("Dressed", true)
end

function Avatar.init()
	local at = if Place.hasLobby then LobbyDef.Centre else WorldDef.Vista
	vista = Instance.new("Part")
	vista.Name = "Vista"
	vista.Anchored, vista.CanCollide, vista.CanQuery, vista.CanTouch = true, false, false, false
	vista.Transparency, vista.Size = 1, Vector3.one
	vista.Position = Vector3.new(at[1], at[2], at[3])
	vista.Parent = workspace
	Net.on("Ready", 1, 3, {}, function(player)
		if not entered[player] then
			player.ReplicationFocus = vista
		end
		Profiles.changed(player)
	end)
	Net.on("Enter", 1, 3, {}, function(player)
		if not entered[player] then
			entered[player] = true
			Avatar.spawn(player)
		end
	end)
	Net.on("SetLook", 2, 4, { ProfileData.validLook }, function(player, look)
		local profile = Profiles.get(player)
		if profile then
			profile.look = {
				glaze = look.glaze,
				seam = look.seam,
				mask = look.mask,
				crest = look.crest,
				shawl = look.shawl,
			}
			profile.created = true
			Avatar.dress(player)
			Profiles.changed(player)
		end
	end)
	Profiles.onLoaded(function(player)
		if entered[player] then
			Avatar.spawn(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		entered[player], spawning[player] = nil, nil
	end)
end

return Avatar
