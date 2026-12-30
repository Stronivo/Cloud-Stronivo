--!strict
-- One place, two jobs. A public server is the Waiting Yard; a reserved server,
-- opened for one group, is the island. In Studio both live in one server, since
-- a file that was never published has nowhere to teleport to.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Place = {}
Place.studio = RunService:IsStudio()
-- set in Studio to skip the yard while working on the island
local direct = Place.studio and workspace:GetAttribute("StartOnIsland") == true
local reserved = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
Place.first = if direct or (reserved and not Place.studio) then "island" else "lobby"
Place.hasLobby = Place.first == "lobby"
Place.hasIsland = Place.first == "island" or Place.studio

function Place.at(player: Player): string
	return player:GetAttribute("Where") or Place.first
end

function Place.onIsland(player: Player): boolean
	return Place.at(player) == "island"
end

function Place.move(player: Player, where: string)
	player:SetAttribute("Where", where)
end

function Place.init()
	workspace:SetAttribute("Place", Place.first)
	local function welcome(player: Player)
		if not player:GetAttribute("Where") then
			Place.move(player, Place.first)
		end
	end
	Players.PlayerAdded:Connect(welcome)
	for _, player in Players:GetPlayers() do
		welcome(player)
	end
end

return Place
