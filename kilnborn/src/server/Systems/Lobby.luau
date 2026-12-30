--!strict
-- Builds the Waiting Yard, watches its squares and sends each group on to an
-- island of its own.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local LobbyDef = require(Shared.LobbyDef)
local ModelBuilder = require(Shared.ModelBuilder)
local Models = require(Shared.Models)
local Waiting = require(Shared.Util.Waiting)
local WorldDef = require(Shared.WorldDef)
local Avatar = require(script.Parent.Avatar)
local Meshes = require(script.Parent.Meshes)
local Net = require(script.Parent.Net)
local Place = require(script.Parent.Place)
local Profiles = require(script.Parent.Profiles)
local Scenery = require(script.Parent.Scenery)
local World = require(script.Parent.World)

local Lobby = {}
local L = Config.Lobby
local TICK, TRIES = 0.2, 4
local CX, FLOOR, CZ = LobbyDef.Centre[1], LobbyDef.Floor, LobbyDef.Centre[3]
local rgb = Color3.fromRGB
local CLAY, SLATE, GOLD = rgb(150, 112, 88), rgb(62, 54, 58), rgb(214, 160, 62)
local leaving: { [Player]: boolean } = {}
local random = Random.new(41)

local function slab(
	parent: Instance,
	name: string,
	size: Vector3,
	at: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size, part.CFrame, part.Color, part.Material = size, at, color, material
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- A crack in the paving, filled with gold, from one point to another.
local function seam(parent: Instance, from: Vector3, to: Vector3)
	local steps = 9
	local side = (to - from).Unit:Cross(Vector3.yAxis)
	local a = from
	for i = 1, steps do
		local b = from:Lerp(to, i / steps)
		if i < steps then
			b += side * random:NextNumber(-1.7, 1.7)
		end
		local wide = random:NextNumber(0.28, 0.55)
		slab(
			parent,
			"Seam",
			Vector3.new(wide, 0.12, (b - a).Magnitude + wide),
			CFrame.lookAt((a + b) / 2, b),
			GOLD,
			Enum.Material.Foil
		).CanCollide =
			false
		a = b
	end
end

local function prop(parent: Instance, name: string, at: CFrame, scale: number)
	ModelBuilder.prop(name, Models.Props[name], at, scale).Parent = parent
end

local function build()
	local root = Instance.new("Folder")
	root.Name = "Lobby"
	Scenery.pourIsles(function() end, LobbyDef.Isles)

	local paving = slab(
		root,
		"Paving",
		Vector3.new(5, LobbyDef.Paving * 2, LobbyDef.Paving * 2),
		CFrame.new(CX, FLOOR - 2.5, CZ) * CFrame.Angles(0, 0, math.rad(90)),
		CLAY,
		Enum.Material.Cobblestone
	)
	paving.Shape = Enum.PartType.Cylinder
	local kerb = paving:Clone()
	kerb.Name, kerb.Material, kerb.Color = "Kerb", Enum.Material.Brick, rgb(132, 70, 52)
	kerb.Size = Vector3.new(4.8, LobbyDef.Paving * 2 + 5, LobbyDef.Paving * 2 + 5)
	kerb.Parent = root

	local middle = Vector3.new(CX, FLOOR, CZ + 4)
	prop(root, "firepit", CFrame.new(middle), 1.5)
	Scenery.fire(root, middle + Vector3.yAxis * 1.2, 1.5)

	for i, square in LobbyDef.Squares do
		local at = CFrame.new(square.x, FLOOR, square.z) * CFrame.Angles(0, square.turn, 0)
		local model = Instance.new("Model")
		model.Name = "Square" .. i
		local half = L.Side / 2
		local base = slab(
			model,
			"Base",
			Vector3.new(L.Side, 0.3, L.Side),
			at * CFrame.new(0, 0.1, 0),
			SLATE,
			Enum.Material.Slate
		)
		model.PrimaryPart = base
		local glow = slab(
			model,
			"Glow",
			Vector3.new(L.Side - 1.6, 0.1, L.Side - 1.6),
			at * CFrame.new(0, 0.28, 0),
			rgb(255, 150, 62),
			Enum.Material.Neon
		)
		glow.CanCollide, glow.CanQuery, glow.CastShadow, glow.Transparency = false, false, false, 0.92
		for side = 0, 3 do
			slab(
				model,
				"Edge",
				Vector3.new(L.Side + 0.5, 0.5, 0.5),
				at * CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, 0.2, half),
				GOLD,
				Enum.Material.Foil
			).CanCollide =
				false
		end
		model:SetAttribute("Count", 0)
		model:AddTag("WaitingSquare")
		model.Parent = root
		prop(root, "kilnarch", at * CFrame.new(0, 0, -half - 3), 0.62)
		for _, x in { -1, 1 } do
			prop(root, "lanternbush", at * CFrame.new(x * (half + 2.6), 0, -half - 1), 0.7)
		end
		seam(
			root,
			middle + Vector3.new(0, 0.06, 0) + (at.Position - middle).Unit * 5,
			(at * CFrame.new(0, 0.06, half + 0.4)).Position
		)
	end

	-- green all round the paving, thickest behind the arches
	local isle = LobbyDef.Isles[1]
	for i = 1, 60 do
		local a = i * 2.39996
		local d = random:NextNumber(64, 84)
		local x, z = CX + math.cos(a) * d, CZ + math.sin(a) * d
		local top = WorldDef.isleAt(isle, x, z)
		if top then
			local behind = math.sin(a) < -0.1
			local name = if i % 5 == 0 and behind
				then "mossoak"
				elseif i % 7 == 0 and behind then "papertree"
				elseif i % 3 == 0 then "fern"
				elseif i % 11 == 0 then "lampbud"
				else "meadow"
			local scale = if name == "mossoak" or name == "papertree"
				then random:NextNumber(0.55, 0.85)
				else random:NextNumber(0.9, 1.5)
			prop(root, name, CFrame.new(x, top - 0.4, z) * CFrame.Angles(0, a, 0), scale)
		end
	end
	for index = 2, #LobbyDef.Isles do
		local far = LobbyDef.Isles[index]
		for i = 1, math.floor(far.r / 3) do
			local a, d = i * 2.39996, far.r * 0.8 * math.sqrt(i / (far.r / 3))
			local x, z = far.x + math.cos(a) * d, far.z + math.sin(a) * d
			local top = WorldDef.isleAt(far, x, z)
			if top then
				local name = if i % 4 == 0 then "papertree" elseif i % 3 == 0 then "fern" else "mossoak"
				prop(root, name, CFrame.new(x, top - 0.6, z), random:NextNumber(0.5, 0.9))
			end
		end
	end
	root.Parent = workspace
end

local function names(party: { Player }): { string }
	local out = {}
	for _, player in party do
		table.insert(out, player.DisplayName)
	end
	return out
end

local function release(party: { Player })
	for _, player in party do
		leaving[player] = nil
		if player.Parent == Players then
			Net.fire(player, "Travel", nil)
			Net.fire(player, "Notify", "The way to the island is blocked. Try the square again.", "danger")
		end
	end
end

-- To a server of their own. Saves are closed first, so the island can open them.
local function teleport(party: { Player })
	local waiting = #party
	for _, player in party do
		task.spawn(function()
			Profiles.release(player)
			waiting -= 1
		end)
	end
	local limit = os.clock() + 12
	while waiting > 0 and os.clock() < limit do
		task.wait(0.1)
	end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false)
	for attempt = 1, TRIES do
		local here = {}
		for _, player in party do
			if player.Parent == Players then
				table.insert(here, player)
			end
		end
		if #here == 0 then
			return
		end
		local ok, problem = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, here, options)
		end)
		if ok then
			return -- TeleportInitFailed speaks up if it still goes wrong
		end
		warn(`[Lobby] teleport {attempt} failed: {problem}`)
		task.wait(attempt)
	end
	for _, player in party do
		task.spawn(Profiles.reopen, player)
	end
	release(party)
end

local function send(party: { Player })
	for _, player in party do
		leaving[player] = true
		Net.fire(player, "Travel", { names = names(party) })
	end
	if not Place.studio then
		teleport(party)
		return
	end
	World.waitUntilReady()
	for _, player in party do
		if player.Parent == Players then
			Place.move(player, "island")
			task.spawn(Avatar.spawn, player)
		end
		leaving[player] = nil
	end
end

function Lobby.init()
	TeleportService.TeleportInitFailed:Connect(function(player, result, problem, placeId, options)
		warn(`[Lobby] {player.Name}: {result.Name} {problem}`)
		if not leaving[player] then
			return
		end
		for _ = 1, TRIES do
			task.wait(if result == Enum.TeleportResult.Flooded then 15 else 2)
			local ok = pcall(function()
				-- the same options lead to the same island, so nobody is left behind
				TeleportService:TeleportAsync(placeId, { player }, options)
			end)
			if ok or player.Parent ~= Players then
				return
			end
		end
		Profiles.reopen(player)
		release({ player })
	end)
	Players.PlayerRemoving:Connect(function(player)
		leaving[player] = nil
	end)
end

function Lobby.start()
	if not Place.hasLobby then
		return
	end
	Meshes.waitForBasics()
	build()
	workspace:SetAttribute("LobbyReady", true)
	local squares = {}
	for i, spot in LobbyDef.Squares do
		squares[i] = {
			spot = spot,
			state = Waiting.new(),
			model = workspace.Lobby:WaitForChild("Square" .. i) :: Instance,
		}
	end
	while true do
		task.wait(TICK)
		local now = workspace:GetServerTimeNow()
		local seated: { [Player]: boolean } = {}
		for _, square in squares do
			local inside = {}
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if
					root
					and not leaving[player]
					and not Place.onIsland(player)
					and (character :: Model):GetAttribute("Dressed")
				then
					local at = (root :: BasePart).Position
					if math.abs(at.Y - FLOOR - 3) < 9 and LobbyDef.inside(square.spot, at.X, at.Z) then
						table.insert(inside, player)
					end
				end
			end
			local party = Waiting.step(square.state, inside, now)
			square.model:SetAttribute("Count", #square.state.members)
			square.model:SetAttribute("Ends", square.state.ends)
			for _, player in square.state.members do
				seated[player] = true
			end
			if party then
				task.spawn(send, party)
			end
		end
		for _, player in Players:GetPlayers() do
			player:SetAttribute("Seated", seated[player] == true)
		end
	end
end

return Lobby
