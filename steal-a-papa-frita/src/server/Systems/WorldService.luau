--!strict
-- Worlds: unlock when Speed reaches the threshold, portals teleport between the hub
-- and world islands, secret passages (TeleportTo attribute) move players around.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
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
				Notify.send(player, "¡Nuevo mundo desbloqueado: " .. def.name .. "!", "rare")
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

function WorldService.goTo(player: Player, worldId: string): boolean
	local now = os.clock()
	if now - (teleportDebounce[player] or 0) < 1.5 then
		return false
	end
	local def = Worlds.get(worldId)
	if not def then
		return false
	end
	if CarryService.kindOf(player) == "stolen" then
		Notify.send(player, "¡No puedes usar portales con una papa robada!", "bad")
		return false
	end
	if not WorldService.isUnlocked(player, worldId) then
		Notify.send(
			player,
			def.name .. " necesita " .. Format.short(def.speedRequired) .. " de velocidad.",
			"bad"
		)
		teleportDebounce[player] = now
		return false
	end
	local destination = MapBuilder.worldSpawns[worldId]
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
		if teleportLimiter:allow(player) and type(worldId) == "string" then
			WorldService.goTo(player, worldId)
		end
	end)
end

function WorldService.start(_self: any)
	for _, portal in MapBuilder.portals do
		local target = portal:GetAttribute("PortalTo")
		portal.Touched:Connect(function(hit)
			local player = Character.playerFromPart(hit)
			if player and type(target) == "string" then
				WorldService.goTo(player, target)
			end
		end)
	end
	-- Secret passages
	for _, d in MapBuilder.root:GetDescendants() do
		if d:IsA("BasePart") then
			local destination = d:GetAttribute("TeleportTo")
			if typeof(destination) == "Vector3" then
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
