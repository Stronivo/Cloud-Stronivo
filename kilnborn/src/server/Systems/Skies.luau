--!strict
-- Starts the shared clock (Util/Sky) and drops cinders during an eruption.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sky = require(Shared.Util.Sky)
local WorldDef = require(Shared.WorldDef)
local Net = require(script.Parent.Net)
local Place = require(script.Parent.Place)
local Vitals = require(script.Parent.Vitals)

local Skies = {}
local C = Config.Sky
local FLAT = Vector3.new(1, 0, 1)
local random = Random.new()

local function now(): number
	return workspace:GetServerTimeNow() - (workspace:GetAttribute("SkyEpoch") :: number)
end

local function seed(): number
	return workspace:GetAttribute("SkySeed") :: number
end

function Skies.isNight(): boolean
	return Sky.isNight(now())
end

-- Towns are spared, and nothing falls on people who are up in the air or away.
local function exposed(at: Vector3, crater: WorldDef.Site): boolean
	if ((at - Vector3.new(crater.x, 0, crater.z)) * FLAT).Magnitude > C.CinderReach then
		return false
	end
	for _, site in WorldDef.Sites do
		if ((at - Vector3.new(site.x, 0, site.z)) * FLAT).Magnitude < site.r + C.CinderRadius then
			return false
		end
	end
	return math.abs(at.Y - WorldDef.heightAt(at.X, at.Z)) < 14
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	if character and character:GetAttribute("Dressed") then
		return character:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	return nil
end

local function drop(near: Vector3, crater: WorldDef.Site)
	local angle, reach = random:NextNumber(0, math.pi * 2), math.sqrt(random:NextNumber()) * 30
	local x, z = near.X + math.cos(angle) * reach, near.Z + math.sin(angle) * reach
	local ground = Vector3.new(x, WorldDef.heightAt(x, z), z)
	if not exposed(ground, crater) then
		return
	end
	Net.fireAll("Cinder", ground, C.CinderFall)
	Net.fireAll("Telegraph", ground, C.CinderRadius, C.CinderFall)
	task.delay(C.CinderFall, function()
		for _, player in Players:GetPlayers() do
			local root = rootOf(player)
			local offset = root and root.Position - ground
			if offset and (offset * FLAT).Magnitude < C.CinderRadius and math.abs(offset.Y) < 10 then
				Vitals.hurt(player, C.CinderDamage, true, ground)
			end
		end
	end)
end

function Skies.init()
	workspace:SetAttribute("SkySeed", random:NextInteger(1, 1e6))
	workspace:SetAttribute("SkyEpoch", workspace:GetServerTimeNow())
end

function Skies.start()
	if not Place.hasIsland then
		return
	end
	local crater = WorldDef.site("firingfloor")
	local warned, wait = -1, 0
	while true do
		local dt = task.wait(0.2)
		local power, number, since = Sky.eruption(now(), seed())
		if power <= 0 then
			continue
		end
		if warned ~= number then
			warned = number
			for _, player in Players:GetPlayers() do
				if Place.onIsland(player) then
					Net.fire(player, "Notify", "The Great Kiln stirs. Cinders will fall around it.", "info")
				end
			end
		end
		wait -= dt
		if since > C.Tremor and power > 0.3 and wait <= 0 then
			wait = C.CinderEvery
			for _, player in Players:GetPlayers() do
				local root = rootOf(player)
				if root and exposed(root.Position, crater) then
					drop(root.Position, crater)
				end
			end
		end
	end
end

return Skies
