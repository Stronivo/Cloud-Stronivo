--!strict
-- Zones along the road. There are no portals: you run down the road. This service
-- tells players when they become fast enough to outrun the parents of a zone
-- (unlockedWorlds now means "fast enough for"), sends them home from the Zones
-- menu, and runs the secret passages (parts with a TeleportTo attribute).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Worlds = require(Shared.Config.Worlds)

local CarryService = require(script.Parent.CarryService)
local DataService = require(script.Parent.DataService)
local MapBuilder = require(script.Parent.MapBuilder)
local SpeedService = require(script.Parent.SpeedService)
local StateService = require(script.Parent.StateService)
local Character = require(script.Parent.Parent.Util.Character)
local Notify = require(script.Parent.Parent.Util.Notify)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)

local WorldService = {}

local teleportDebounce: { [Player]: number } = {}
local teleportLimiter = RateLimiter.new(3, 0.5)

function WorldService.isUnlocked(player: Player, worldId: string): boolean
	local data = DataService.get(player)
	return data ~= nil and table.find(data.unlockedWorlds, worldId) ~= nil
end

local function checkUnlocks(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	for _, def in Worlds.LIST do
		if data.speed >= def.speedRequired and not table.find(data.unlockedWorlds, def.id) then
			table.insert(data.unlockedWorlds, def.id)
			StateService.markDirty(player)
			if def.speedRequired > 0 then
				Notify.send(player, "You're fast enough for " .. def.name .. " now!", "rare")
			end
		end
	end
end

local function teleport(player: Player, cframe: CFrame)
	local character = player.Character
	if character and Character.humanoid(player) then
		character:PivotTo(cframe)
	end
end

-- "Home" sends you to your own base. Zone ids are only reachable on foot, except
-- through the Studio debug command (force = true).
function WorldService.goTo(player: Player, worldId: string, force: boolean?): boolean
	local now = os.clock()
	if now - (teleportDebounce[player] or 0) < 1.5 then
		return false
	end
	if worldId ~= "Home" and not force then
		return false
	end
	if CarryService.isCarrying(player) and not force then
		Notify.send(player, "Run home with the Papa, no shortcuts!", "bad")
		return false
	end
	local destination: CFrame? = MapBuilder.worldSpawns[worldId]
	if worldId == "Home" then
		local plotIndex = player:GetAttribute("PlotIndex")
		local plot = if type(plotIndex) == "number" then MapBuilder.plots[plotIndex] else nil
		if plot then
			destination = plot.spawn
		end
	end
	if not destination then
		return false
	end
	teleportDebounce[player] = now
	teleport(player, destination)
	return true
end

function WorldService.init(_self: any)
	DataService.ProfileLoaded:Connect(checkUnlocks)
	SpeedService.SpeedChanged:Connect(function(player)
		checkUnlocks(player)
	end)
	Remotes.event("TeleportWorld").OnServerEvent:Connect(function(player, worldId: unknown)
		if teleportLimiter:allow(player) and worldId == "Home" then
			WorldService.goTo(player, "Home")
		end
	end)
end

function WorldService.start(_self: any)
	-- Secret passages
	for _, d in MapBuilder.root:GetDescendants() do
		if d:IsA("BasePart") then
			local destination = d:GetAttribute("TeleportTo")
			if typeof(destination) == "Vector3" then
				d.CanTouch = true
				d.Touched:Connect(function(hit)
					local player = Character.playerFromPart(hit)
					if player and os.clock() - (teleportDebounce[player] or 0) > 1.5 then
						teleportDebounce[player] = os.clock()
						teleport(player, CFrame.new(destination))
					end
				end)
			end
		end
	end
end

return WorldService
