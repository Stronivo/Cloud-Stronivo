--!strict
-- The big shapes of the landscape that a height field cannot hold: islands in
-- the air, waterfalls, bridges, the raft village and the plume over the kiln.
-- Used by World; everything is placed from WorldDef, so every server matches.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ModelBuilder = require(Shared.ModelBuilder)
local Models = require(Shared.Models)
local WorldDef = require(Shared.WorldDef)

local Scenery = {}
local VOXEL = Config.World.Voxel
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local WOOD, ROPE = Color3.fromRGB(126, 90, 64), Color3.fromRGB(206, 172, 104)

local function block(name: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size, part.CFrame = size, at
	part.Color, part.Material = color, material
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return part
end

local function ghost(name: string, at: Vector3): Part
	local part = block(name, Vector3.one, CFrame.new(at), WOOD, Enum.Material.SmoothPlastic)
	part.Transparency = 1
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	return part
end

-- Adds the islands to whatever terrain is already there.
function Scenery.pourIsles(breathe: () -> (), isles: { any }?)
	local terrain: any = workspace.Terrain
	local function snap(v: number): number
		return math.floor(v / VOXEL) * VOXEL
	end
	for _, isle in isles or WorldDef.Isles do
		local reach = isle.r * 1.35
		local low =
			Vector3.new(snap(isle.x - reach), snap(isle.y - isle.depth * 1.5 - 10), snap(isle.z - reach))
		local high =
			Vector3.new(snap(isle.x + reach) + VOXEL, snap(isle.y + 16), snap(isle.z + reach) + VOXEL)
		local region = Region3.new(low, high)
		local data =
			terrain:ReadVoxelChannels(region, VOXEL, { "SolidMaterial", "SolidOccupancy", "LiquidOccupancy" })
		local size = (high - low) / VOXEL
		for i = 1, size.X do
			local x = low.X + (i - 0.5) * VOXEL
			for k = 1, size.Z do
				local z = low.Z + (k - 0.5) * VOXEL
				local top, bottom = WorldDef.isleAt(isle, x, z)
				if top and bottom then
					for j = 1, size.Y do
						local base = low.Y + (j - 1) * VOXEL
						local fill =
							math.clamp((math.min(top, base + VOXEL) - math.max(bottom, base)) / VOXEL, 0, 1)
						if fill > data.SolidOccupancy[i][j][k] then
							data.SolidOccupancy[i][j][k] = fill
							data.SolidMaterial[i][j][k] = if base + VOXEL > top - 5
								then (if (i + k) % 7 < 4
									then Enum.Material.Grass
									else Enum.Material.LeafyGrass)
								elseif (j + math.floor(i / 5)) % 6 < 2 then Enum.Material.Limestone
								else Enum.Material.Rock
						end
					end
				end
			end
		end
		-- the read result carries a Size field that the write refuses
		terrain:WriteVoxelChannels(region, VOXEL, {
			SolidMaterial = data.SolidMaterial,
			SolidOccupancy = data.SolidOccupancy,
			LiquidOccupancy = data.LiquidOccupancy,
		})
		breathe()
	end
end

local function stand(parent: Instance, name: string, at: Vector3, scale: number, turn: number)
	ModelBuilder.prop(name, Models.Props[name], CFrame.new(at) * CFrame.Angles(0, turn, 0), scale).Parent =
		parent
end

-- Woods on every island, in the sea and in the air.
function Scenery.plantIslands(parent: Instance, breathe: () -> ())
	local random = Random.new(Config.World.Seed + 5)
	local function plant(
		x: number,
		z: number,
		radius: number,
		count: number,
		top: (number, number) -> number?
	)
		for i = 1, count do
			local a = i * 2.39996 + random:NextNumber(-0.3, 0.3)
			local d = radius * math.sqrt((i - 0.4) / count)
			local px, pz = x + math.cos(a) * d, z + math.sin(a) * d
			local y = top(px, pz)
			if y then
				local name = if i % 4 == 0
					then "broadleaf"
					elseif i % 5 == 1 then "fern"
					elseif i % 7 == 3 then "papertree"
					else "mossoak"
				local scale = random:NextNumber(0.65, 1.15)
				stand(parent, name, Vector3.new(px, y - 0.8 * scale, pz), scale, random:NextNumber(0, 6.28))
			end
			breathe()
		end
	end
	for _, islet in WorldDef.Islets do
		plant(islet[1], islet[2], islet[3] * 0.62, math.floor(islet[3] / 5), function(x, z)
			local h = WorldDef.heightAt(x, z)
			return if h > 12 then h else nil
		end)
	end
	for _, isle in WorldDef.Isles do
		plant(isle.x, isle.z, isle.r * 0.78, math.floor(isle.r / 3.4), function(x, z)
			local top = WorldDef.isleAt(isle, x, z)
			return top
		end)
	end
end

-- One fall: a sheet of water, a faster streak over it, and mist at the foot.
local function pourFall(parent: Instance, lip: Vector3, foot: Vector3, width: number, far: boolean)
	local model = Instance.new("Model")
	model.Name = "Waterfall"
	-- the high falls are landmarks, so they never stream out
	model.ModelStreamingMode = if far
		then Enum.ModelStreamingMode.Persistent
		else Enum.ModelStreamingMode.Atomic
	local top, bottom = ghost("Lip", lip), ghost("Foot", foot)
	top.Parent, bottom.Parent = model, model
	-- the water itself is hung by every client (Controllers/Falls)
	model:SetAttribute("Lip", lip)
	model:SetAttribute("Foot", foot)
	model:SetAttribute("Width", width)
	CollectionService:AddTag(model, "Fall")
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = SMOKE
	mist.Rate, mist.Lifetime = 9, NumberRange.new(1.4, 2.4)
	mist.Speed, mist.SpreadAngle = NumberRange.new(3, 8), Vector2.new(70, 70)
	mist.Size = NumberSequence.new(width * 0.4, width * 0.95)
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.LightInfluence = 1
	mist.Parent = bottom
	model.Parent = parent
end

-- Walks from open water toward land and returns the edge of the first cliff.
local function cliff(x: number, z: number, dx: number, dz: number, reach: number): (Vector3?, Vector3?)
	local foot: Vector3? = nil
	for s = 0, reach, 3 do
		local px, pz = x + dx * s, z + dz * s
		local h = WorldDef.heightAt(px, pz)
		if h < -1 then
			foot = Vector3.new(px, 0, pz)
		elseif foot and h > 24 then
			if (foot - Vector3.new(px, 0, pz)).Magnitude > 40 then
				return nil, nil
			end
			return Vector3.new(px, h + 0.4, pz), foot
		end
	end
	return nil, nil
end

function Scenery.falls(parent: Instance, breathe: () -> ())
	local placed: { Vector3 } = {}
	local function try(x: number, z: number, dx: number, dz: number, reach: number)
		local lip, foot = cliff(x, z, dx, dz, reach)
		if not lip or not foot or WorldDef.lavaDistance(lip.X, lip.Z) < 50 then
			return
		end
		local land = WorldDef.regionAt(lip.X, lip.Z)
		if land ~= "paperwood" and land ~= "stacks" then
			return
		end
		for _, other in placed do
			if (other - foot).Magnitude < 105 then
				return
			end
		end
		for _, bridge in WorldDef.Bridges do
			for _, tip in { bridge.from, bridge.to } do
				if (Vector3.new(tip[1], 0, tip[2]) - foot).Magnitude < 60 then
					return
				end
			end
		end
		table.insert(placed, foot)
		local side = Vector3.new(-dz, 0, dx)
		pourFall(parent, lip, foot, 10 + #placed * 5 % 9, false)
		for _, s in { -1, 1 } do
			local rock = lip + side * s * 9
			local at = Vector3.new(rock.X, WorldDef.heightAt(rock.X, rock.Z), rock.Z)
			stand(parent, "fallrock", at, 1, s + #placed)
		end
		breathe()
	end
	for _, path in WorldDef.Rivers do
		for i = 1, #path - 1 do
			local a, b = path[i], path[i + 1]
			local length = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
			local dx, dz = (b[1] - a[1]) / length, (b[2] - a[2]) / length
			for s = 20, length, 40 do
				try(a[1] + dx * s, a[2] + dz * s, -dz, dx, 130)
				try(a[1] + dx * s, a[2] + dz * s, dz, -dx, 130)
			end
		end
	end
	for degrees = 0, 354, 6 do
		local c, s = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
		try(c * 1240, s * 1240, -c, -s, 620)
	end
	for index, isle in WorldDef.Isles do
		for n = 0, 1 do
			local angle = index * 1.9 + n * 2.6
			local c, s = math.cos(angle), math.sin(angle)
			local rim: Vector3? = nil
			for d = isle.r * 0.4, isle.r * 1.3, 2 do
				local x, z = isle.x + c * d, isle.z + s * d
				local top = WorldDef.isleAt(isle, x, z)
				if not top then
					break
				end
				rim = Vector3.new(x, top, z)
			end
			if rim then
				local x, z = rim.X + c * 9, rim.Z + s * 9
				local floor = math.max(WorldDef.heightAt(x, z), 0)
				pourFall(parent, rim, Vector3.new(x, floor, z), 8 + isle.r * 0.09, true)
			end
		end
		breathe()
	end
end

-- Planks between two points, hanging `sag` studs in the middle, with rope rails.
local function span(parent: Instance, a: Vector3, b: Vector3, sag: number)
	local model = Instance.new("Model")
	model.Name = "Bridge"
	local flat = (b - a) * Vector3.new(1, 0, 1)
	local count = math.max(2, math.ceil(flat.Magnitude / 4.4))
	local function at(t: number): Vector3
		return a:Lerp(b, t) - Vector3.yAxis * sag * 4 * t * (1 - t)
	end
	local side = Vector3.new(-flat.Unit.Z, 0, flat.Unit.X) * 4.6
	for i = 1, count do
		local p, q = at((i - 1) / count), at(i / count)
		local shade = WOOD:Lerp(Color3.new(0, 0, 0), (i * 7 % 5) * 0.05)
		local size = Vector3.new(9, 0.7, (q - p).Magnitude + 0.05)
		block("Plank", size, CFrame.lookAt((p + q) / 2, q), shade, Enum.Material.WoodPlanks).Parent = model
	end
	local posts = math.max(1, math.ceil(count / 4))
	for i = 0, posts do
		local here = at(i / posts)
		for _, s in { -1, 1 } do
			local foot = here + side * s
			local thick = if i == 0 or i == posts then 1.1 else 0.5
			block(
				"Post",
				Vector3.new(thick, 5, thick),
				CFrame.new(foot + Vector3.yAxis * 1.8),
				WOOD,
				Enum.Material.Wood
			).Parent =
				model
			if i < posts then
				local p, q = foot + Vector3.yAxis * 3.9, at((i + 1) / posts) + side * s + Vector3.yAxis * 3.9
				local rail = block(
					"Rope",
					Vector3.new(0.3, 0.3, (q - p).Magnitude),
					CFrame.lookAt((p + q) / 2, q),
					ROPE,
					Enum.Material.Fabric
				)
				rail.CastShadow = false
				rail.Parent = model
			end
		end
	end
	model.Parent = parent
end

function Scenery.bridges(parent: Instance, breathe: () -> ())
	local function shore(p: { number }): Vector3
		return Vector3.new(p[1], WorldDef.heightAt(p[1], p[2]) + 0.3, p[2])
	end
	for _, bridge in WorldDef.Bridges do
		span(parent, shore(bridge.from), shore(bridge.to), bridge.sag)
		breathe()
	end
	-- the raft village: decks in the lagoon, joined to each other and the shore
	local deck, height = WorldDef.Decks, WorldDef.DeckHeight
	for i, spot in deck do
		local here = Vector3.new(spot[1], height, spot[2])
		stand(parent, if i % 3 == 0 then "openraft" else "raft", here, 1, i * 1.3)
		local after = deck[i + 1]
		if after then
			local there = Vector3.new(after[1], height, after[2])
			local step = (there - here).Unit * 14
			span(parent, here + step, there - step, 0)
		end
		breathe()
	end
	for _, link in WorldDef.DeckLinks do
		local spot = deck[link.deck]
		local here, land = Vector3.new(spot[1], height, spot[2]), shore(link.shore)
		span(parent, here + ((land - here) * Vector3.new(1, 0, 1)).Unit * 14, land, 0)
	end
end

-- Low cloud over the rivers. Slow, large and faint.
function Scenery.mist(parent: Instance)
	for _, path in WorldDef.Rivers do
		for i = 1, #path - 1 do
			local a, b = path[i], path[i + 1]
			local at = Vector3.new((a[1] + b[1]) / 2, 0, (a[2] + b[2]) / 2)
			if WorldDef.regionAt(at.X, at.Z) == "greatkiln" then
				continue
			end
			local bank = ghost("Mist", at + Vector3.yAxis * 16)
			bank.Size = Vector3.new(130, 6, 130)
			local cloud = Instance.new("ParticleEmitter")
			cloud.Texture = SMOKE
			cloud.Rate, cloud.Lifetime = 1.4, NumberRange.new(14, 20)
			cloud.Speed, cloud.SpreadAngle = NumberRange.new(0.6, 2), Vector2.new(180, 180)
			cloud.Size = NumberSequence.new(46, 80)
			cloud.Rotation, cloud.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-3, 3)
			cloud.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.4, 0.86),
				NumberSequenceKeypoint.new(1, 1),
			})
			cloud.LightInfluence = 1
			cloud.Parent = bank
			bank.Parent = parent
		end
	end
end

-- Smoke that can be seen from every land.
-- An open fire: tongues of flame, sparks and a thread of smoke.
function Scenery.fire(parent: Instance, at: Vector3, size: number)
	local hearth = ghost("Hearth", at)
	hearth.Size = Vector3.new(1.9, 0.3, 1.9) * size
	local function emitter(name: string, texture: string): ParticleEmitter
		local made = Instance.new("ParticleEmitter")
		made.Name = name
		made.Texture = "rbxasset://textures/particles/" .. texture
		made.EmissionDirection = Enum.NormalId.Top
		made.Parent = hearth
		return made
	end
	local flame = emitter("Flame", "fire_main.dds")
	flame.Rate, flame.Lifetime = 34, NumberRange.new(0.45, 0.95)
	flame.Speed, flame.SpreadAngle = NumberRange.new(3 * size, 5.5 * size), Vector2.new(9, 9)
	flame.Acceleration = Vector3.new(0.4, 2.5, 0)
	flame.Rotation, flame.RotSpeed = NumberRange.new(-25, 25), NumberRange.new(-50, 50)
	flame.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.5 * size),
		NumberSequenceKeypoint.new(0.3, 2.1 * size),
		NumberSequenceKeypoint.new(1, 0.3 * size),
	})
	flame.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 130)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 142, 48)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 48, 18)),
	})
	flame.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7),
		NumberSequenceKeypoint.new(0.2, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	flame.LightEmission, flame.LightInfluence, flame.Brightness = 0.85, 0, 2.2
	local sparks = emitter("Sparks", "sparkles_main.dds")
	sparks.Rate, sparks.Lifetime = 5, NumberRange.new(1.2, 2.6)
	sparks.Speed, sparks.SpreadAngle = NumberRange.new(4 * size, 8 * size), Vector2.new(24, 24)
	sparks.Acceleration, sparks.Drag = Vector3.new(0.6, 1, 0), 0.8
	sparks.Size = NumberSequence.new(0.17 * size, 0.03)
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 160, 70))
	sparks.LightEmission, sparks.LightInfluence, sparks.Brightness = 1, 0, 3
	local smoke = emitter("Smoke", "smoke_main.dds")
	smoke.Rate, smoke.Lifetime = 3, NumberRange.new(3, 5)
	smoke.Speed, smoke.SpreadAngle = NumberRange.new(4 * size, 6 * size), Vector2.new(8, 8)
	smoke.Acceleration = Vector3.new(0.7, 0, 0.3)
	smoke.Rotation, smoke.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-15, 15)
	smoke.Size = NumberSequence.new(1.2 * size, 5 * size)
	smoke.Color = ColorSequence.new(Color3.fromRGB(112, 104, 104))
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.82),
		NumberSequenceKeypoint.new(1, 1),
	})
	hearth:AddTag("Hearth")
	hearth.Parent = parent
end

function Scenery.plume(parent: Instance)
	local floor = WorldDef.site("firingfloor")
	local model = Instance.new("Model")
	model.Name = "Plume"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local vent = ghost("Vent", Vector3.new(floor.x, 400, floor.z))
	vent.Size = Vector3.new(110, 4, 110)
	vent.Parent = model
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = SMOKE
	smoke.Rate, smoke.Lifetime = 5, NumberRange.new(16, 22)
	smoke.Speed, smoke.SpreadAngle = NumberRange.new(13, 19), Vector2.new(10, 10)
	smoke.Acceleration = Vector3.new(1.1, 0, 0.5)
	smoke.RotSpeed, smoke.Rotation = NumberRange.new(-6, 6), NumberRange.new(0, 360)
	smoke.Size = NumberSequence.new(70, 190)
	smoke.Color = ColorSequence.new(Color3.fromRGB(96, 62, 56), Color3.fromRGB(58, 54, 60))
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.1, 0.35),
		NumberSequenceKeypoint.new(0.7, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.LightInfluence = 0.6
	smoke.Parent = vent
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Rate, sparks.Lifetime = 26, NumberRange.new(4, 8)
	sparks.Speed, sparks.SpreadAngle = NumberRange.new(24, 50), Vector2.new(28, 28)
	sparks.Acceleration = Vector3.new(0, -7, 0)
	sparks.Size = NumberSequence.new(3.4, 0.4)
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 150, 60))
	sparks.LightEmission = 1
	sparks.Parent = vent
	model.Parent = parent
end

return Scenery
