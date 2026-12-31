--!strict
--!native
-- Pours the terrain, then builds settlements, wild props and townspeople from
-- WorldDef, Settlements and Dialogue. Same seed, same world, every server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Dialogue = require(Shared.Dialogue)
local Figure = require(Shared.Figure)
local ModelBuilder = require(Shared.ModelBuilder)
local Models = require(Shared.Models)
local Settlements = require(Shared.Settlements)
local WorldDef = require(Shared.WorldDef)
local Meshes = require(script.Parent.Meshes)
local Place = require(script.Parent.Place)
local Scenery = require(script.Parent.Scenery)

export type Node = { item: string, amount: number, reach: number, at: Vector3, find: string? }
local World = {
	ready = false,
	nodes = {} :: { Node }, -- everything that can be gathered
	benches = {} :: { Vector3 },
}

local SIZE, VOXEL = Config.World.Size, Config.World.Voxel
local CELLS = SIZE / VOXEL
local HALF = SIZE / 2
local CHUNK = 32
local SLICE = 0.06

local sliceStart = 0
local function breathe()
	if os.clock() - sliceStart > SLICE then
		task.wait()
		sliceStart = os.clock()
	end
end

local PALETTE = {
	Grass = { 78, 92, 50 },
	LeafyGrass = { 64, 86, 44 },
	Ground = { 150, 112, 80 },
	Slate = { 92, 76, 74 },
	Sand = { 196, 170, 138 },
	Salt = { 206, 190, 178 },
	CrackedLava = { 255, 128, 40 },
	Limestone = { 176, 166, 140 },
	Sandstone = { 140, 120, 98 },
	Rock = { 104, 106, 100 },
}

local function heightGrid(): { { number } }
	local grid = table.create(CELLS + 2)
	for ix = 0, CELLS + 1 do
		local row = table.create(CELLS + 2)
		local x = -HALF + (ix - 0.5) * VOXEL
		for iz = 0, CELLS + 1 do
			row[iz + 1] = WorldDef.heightAt(x, -HALF + (iz - 0.5) * VOXEL)
		end
		grid[ix + 1] = row
		breathe()
	end
	return grid
end

local function pourChunk(terrain: any, grid: { { number } }, cx: number, cz: number)
	local low, high = math.huge, -math.huge
	for ix = cx, cx + CHUNK - 1 do
		local row = grid[ix + 1]
		for iz = cz, cz + CHUNK - 1 do
			local h = row[iz + 1]
			low, high = math.min(low, h), math.max(high, h)
		end
	end
	if low < Config.World.WaterLevel then
		high = math.max(high, Config.World.WaterLevel)
	end
	local y0 = math.floor((low - 14) / VOXEL) * VOXEL
	local y1 = math.ceil((high + 1) / VOXEL) * VOXEL
	local ny = (y1 - y0) / VOXEL
	local air = Enum.Material.Air
	local material, solid, liquid = table.create(CHUNK), table.create(CHUNK), table.create(CHUNK)
	for i = 1, CHUNK do
		local ix = cx + i - 1
		local x = -HALF + (ix - 0.5) * VOXEL
		local mx, sx, lx = table.create(ny), table.create(ny), table.create(ny)
		for j = 1, ny do
			mx[j], sx[j], lx[j] = table.create(CHUNK, air), table.create(CHUNK, 0), table.create(CHUNK, 0)
		end
		for k = 1, CHUNK do
			local iz = cz + k - 1
			local h = grid[ix + 1][iz + 1]
			local dx = grid[ix + 2][iz + 1] - grid[ix][iz + 1]
			local dz = grid[ix + 1][iz + 2] - grid[ix + 1][iz]
			local slope = math.sqrt(dx * dx + dz * dz) / (2 * VOXEL)
			local z = -HALF + (iz - 0.5) * VOXEL
			local top = (Enum.Material :: any)[WorldDef.materialAt(x, z, h, slope)]
			for j = 1, ny do
				local base = y0 + (j - 1) * VOXEL
				-- the engine draws the surface half a voxel above the filled part
				local fill = math.clamp((h - base) / VOXEL - 0.5, 0, 1)
				if fill > 0.004 then
					mx[j][k], sx[j][k] = top, fill
				end
				if base < Config.World.WaterLevel and fill < 1 then
					lx[j][k] = 1
				end
			end
		end
		material[i], solid[i], liquid[i] = mx, sx, lx
	end
	local corner = Vector3.new(-HALF + (cx - 1) * VOXEL, y0, -HALF + (cz - 1) * VOXEL)
	terrain:WriteVoxelChannels(
		Region3.new(corner, corner + Vector3.new(CHUNK * VOXEL, y1 - y0, CHUNK * VOXEL)),
		VOXEL,
		{ SolidMaterial = material, SolidOccupancy = solid, LiquidOccupancy = liquid }
	)
end

local function pourTerrain()
	local terrain: any = workspace.Terrain
	terrain:Clear()
	for name, c in PALETTE do
		terrain:SetMaterialColor((Enum.Material :: any)[name], Color3.fromRGB(c[1], c[2], c[3]))
	end
	terrain.WaterColor = Color3.fromRGB(22, 58, 58)
	terrain.WaterTransparency = 0.5
	terrain.WaterReflectance = 0.9
	terrain.WaterWaveSize = 0.18
	terrain.WaterWaveSpeed = 8
	local grid = heightGrid()
	for cx = 1, CELLS, CHUNK do
		for cz = 1, CELLS, CHUNK do
			pourChunk(terrain, grid, cx, cz)
			breathe()
		end
	end
end

local function ground(x: number, z: number): Vector3
	return Vector3.new(x, WorldDef.heightAt(x, z), z)
end

-- Clients find gatherable things by tag and answer with the node number.
local function register(model: Model, node: Node)
	table.insert(World.nodes, node)
	model:SetAttribute("Node", #World.nodes)
	model:SetAttribute("Item", node.item)
	model:SetAttribute("Reach", node.reach)
	model:SetAttribute("Find", node.find)
	model:AddTag("Gather")
end

-- Props that burn: how high the flames start and how large they are.
local FIRES = { firepit = { up = 0.8, size = 1 }, watchkiln = { up = 41.6, size = 2.1 } }

local function place(parent: Instance, name: string, at: CFrame, scale: number?)
	local spec = assert(Models.Props[name], "unknown prop " .. name)
	local model = ModelBuilder.prop(name, spec, at, scale)
	local yields = Settlements.Yields[name]
	if yields then
		local item = if yields.by then yields.by[WorldDef.regionAt(at.X, at.Z)] else yields.item
		local reach = yields.reach * math.max(1, scale or 1)
		register(model, { item = item :: string, amount = yields.amount, reach = reach, at = at.Position })
	elseif name == "workbench" then
		table.insert(World.benches, at.Position)
	end
	local fire = FIRES[name]
	if fire then
		Scenery.fire(model, at * (Vector3.yAxis * fire.up * (scale or 1)), fire.size * (scale or 1))
	end
	model.Parent = parent
	breathe()
end

local function facing(from: Vector3, x: number, z: number): CFrame
	local target = Vector3.new(x, from.Y, z)
	return if (target - from).Magnitude > 1 then CFrame.lookAt(from, target) else CFrame.new(from)
end

-- Old fires in the wood; the last one of the trail stands at the Cooling Bed.
local function lightTrail(parent: Instance)
	local fires = WorldDef.Trail.fires
	for i = 1, #fires - 1 do
		place(parent, "firepit", CFrame.new(ground(fires[i][1], fires[i][2])), 0.8)
	end
	for i, shell in WorldDef.Trail.shells do
		local spec = Models.Creatures.snailhouse
		local at = ground(shell[1], shell[2]) + Vector3.yAxis * (spec.ground - 0.4)
		local model = ModelBuilder.prop("snailhouse", spec, CFrame.new(at) * CFrame.Angles(0, i * 1.9, 0))
		model.Name = "Sleeper" .. i
		model.Parent = parent
	end
end

local function buildSettlements(parent: Instance)
	for siteId, entries in Settlements.Sites do
		local site = WorldDef.site(siteId)
		local folder = Instance.new("Folder")
		folder.Name = siteId
		folder.Parent = parent
		for _, entry in entries do
			local spots: { Vector3 } = {}
			if entry.ring then
				local count, radius, first = entry.ring[1], entry.ring[2], entry.ring[3]
				for i = 0, count - 1 do
					local a = math.rad(first + i * 360 / count)
					table.insert(spots, ground(site.x + math.cos(a) * radius, site.z + math.sin(a) * radius))
				end
			elseif entry.at then
				table.insert(spots, ground(site.x + entry.at[1], site.z + entry.at[2]))
			end
			for _, spot in spots do
				place(folder, entry.prop, facing(spot, site.x, site.z), entry.scale)
			end
		end
	end
end

local function hideFinds(parent: Instance)
	for id, find in Settlements.Finds do
		local site = WorldDef.site(find.site)
		local spot = ground(site.x + find.at[1], site.z + find.at[2])
		local model = ModelBuilder.prop(find.prop, Models.Props[find.prop], CFrame.new(spot))
		model.Name = id
		register(model, { item = find.item, amount = 1, reach = 11, at = spot, find = id })
		model.Parent = parent
	end
end

local function nearSite(x: number, z: number, margin: number): boolean
	for _, site in WorldDef.Sites do
		if (x - site.x) ^ 2 + (z - site.z) ^ 2 < (site.r + margin) ^ 2 then
			return true
		end
	end
	return false
end

World.nearSite = nearSite

local function onTrail(x: number, z: number): boolean
	for _, list in { WorldDef.Trail.fires, WorldDef.Trail.shells } do
		for _, spot in list do
			if (x - spot[1]) ^ 2 + (z - spot[2]) ^ 2 < 144 then
				return true
			end
		end
	end
	return false
end

local function scatterProps(parent: Instance)
	local random = Random.new(Config.World.Seed)
	local regions = {}
	for _, region in WorldDef.Regions do
		regions[region.id] = region
	end
	for _, rule in Settlements.Scatter do
		local region = if rule.zone then (WorldDef :: any)[rule.zone] else regions[rule.region]
		local placed: { Vector3 } = {}
		for _ = 1, rule.count * 8 do
			if #placed >= rule.count then
				break
			end
			local a, d = random:NextNumber(0, math.pi * 2), math.sqrt(random:NextNumber()) * region.r * 1.1
			local x, z = region.x + math.cos(a) * d, region.z + math.sin(a) * d
			local scale, turn =
				random:NextNumber(rule.scale[1], rule.scale[2]), random:NextNumber(0, math.pi * 2)
			local h = WorldDef.heightAt(x, z)
			local slope = math.abs(WorldDef.heightAt(x + 4, z) - h)
				+ math.abs(WorldDef.heightAt(x, z + 4) - h)
			local ok = math.max(math.abs(x), math.abs(z)) < 860
				and WorldDef.regionAt(x, z) == rule.region
				and h >= rule.height[1]
				and h <= rule.height[2]
				and slope / 4 <= rule.slope
				and WorldDef.lavaDistance(x, z) > 20
				and WorldDef.bridgeDistance(x, z) > 14
				and not nearSite(x, z, 4)
			if ok then
				for _, other in placed do
					if (other.X - x) ^ 2 + (other.Z - z) ^ 2 < rule.gap ^ 2 then
						ok = false
						break
					end
				end
			end
			if ok then
				table.insert(placed, Vector3.new(x, h, z))
				if not onTrail(x, z) then
					place(
						parent,
						rule.prop,
						CFrame.new(x, h - 0.6 * scale, z) * CFrame.Angles(0, turn, 0),
						scale
					)
				end
			end
			breathe()
		end
	end
end

-- A small warm light every so often keeps lava readable at night.
local function lightLava(parent: Instance)
	for _, path in WorldDef.LavaPaths do
		for i = 1, #path - 1 do
			local a, b = path[i], path[i + 1]
			for t = 0.25, 0.75, 0.5 do
				local x, z = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
				local anchor = Instance.new("Part")
				anchor.Name = "LavaGlow"
				anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch =
					true, false, false, false
				anchor.Transparency = 1
				anchor.Size = Vector3.one
				anchor.Position = ground(x, z) + Vector3.new(0, 9, 0)
				local light = Instance.new("PointLight")
				light.Color = Color3.fromRGB(255, 120, 44)
				light.Range, light.Brightness, light.Shadows = 60, 2.4, false
				light.Parent = anchor
				anchor.Parent = parent
			end
		end
	end
end

local NPC_STYLE = {
	pell = { mask = "split", crest = "handles" },
	teasel = { mask = "round", crest = "reeds" },
	osier = { mask = "tall", crest = "reeds" },
	cinnabar = { mask = "tall", crest = "spout" },
	ferrous = { mask = "brow", crest = "none" },
	brack = { mask = "brow", crest = "fin" },
}

local function settleTownspeople(parent: Instance)
	for id, npc in Dialogue do
		local style = (NPC_STYLE :: any)[id]
		if style then
			local site = WorldDef.site(npc.site)
			local spot = ground(site.x + npc.offset[1], site.z + npc.offset[2])
			local ok, rig = pcall(function()
				return Players:CreateHumanoidModelFromDescriptionAsync(
					Figure.description(),
					Enum.HumanoidRigType.R15
				)
			end)
			if not ok then
				warn(`[World] {id} could not be built: {rig}`)
				continue
			end
			rig.Name = id
			ModelBuilder.dress(rig, {
				glaze = npc.glaze,
				shawl = npc.shawl,
				seam = { 246, 196, 86 },
				mask = style.mask,
				crest = style.crest,
			})
			local humanoid = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
			humanoid.DisplayName = npc.name
			humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			humanoid.NameDisplayDistance = 45
			local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
			root.Anchored = true
			-- Townspeople look outward, toward whoever is arriving.
			local feet = humanoid.HipHeight + root.Size.Y / 2
			local away = Vector3.new(npc.offset[1], 0, npc.offset[2]).Unit
			rig:PivotTo(CFrame.lookAlong(spot + Vector3.new(0, feet, 0), away))
			rig.Parent = parent
			local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
			animator.Parent = humanoid
			local idle = Instance.new("Animation")
			idle.AnimationId = "rbxassetid://507766388"
			local track = animator:LoadAnimation(idle)
			track.Looped = true
			track:Play()
		end
	end
end

function World.waitUntilReady()
	while not World.ready do
		task.wait(0.1)
	end
end

function World.start()
	if not Place.hasIsland then
		return -- this server is only a waiting yard
	end
	local began = os.clock()
	sliceStart = began
	local root = Instance.new("Folder")
	root.Name = "World"
	root.Parent = workspace
	local function group(name: string): Folder
		local folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = root
		return folder
	end
	pourTerrain()
	Scenery.pourIsles(breathe)
	local poured = os.clock()
	Meshes.waitUntilReady()
	buildSettlements(group("Settlements"))
	lightTrail(group("Trail"))
	hideFinds(group("Finds"))
	settleTownspeople(group("Npcs"))
	lightLava(group("Lights"))
	Scenery.bridges(group("Bridges"), breathe)
	local sky = group("Sky")
	Scenery.plume(sky)
	Scenery.mist(sky)
	World.ready = true
	workspace:SetAttribute("WorldReady", true)
	Scenery.falls(group("Falls"), breathe)
	Scenery.plantIslands(group("Islands"), breathe)
	scatterProps(group("Wild"))
	print(
		string.format(
			"[World] terrain %.1fs, everything %.1fs, %d instances",
			poured - began,
			os.clock() - began,
			#root:GetDescendants()
		)
	)
end

return World
