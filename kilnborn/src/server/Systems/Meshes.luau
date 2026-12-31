--!strict
-- Unpacks the Blender models in ServerStorage.Meshes into ready MeshParts under
-- ReplicatedStorage.Assets, one folder per model. The geometry travels inside
-- the place file, so nothing has to be uploaded. The same models with a fifth of
-- the triangles (ServerStorage.Lite) follow into ReplicatedStorage.Light; which
-- of the two a player sees is up to their own machine (client Detail).
--
-- Each module is base64 over zstd over: u8 pieces, then per piece
--   name, material, rides, skin (u8 length + text),
--   u8 flags (1 solid, 2 glow, 4 light, 8 texture places),
--   u8 shine %, u8 clear %, [light: 3 f32 position, 3 u8 colour, f32 range],
--   6 f32 bounds, u16 vertices, faces, colours, normals,
--   u16 x[], y[], z[] within the bounds, u8 colours, i8 normals / 31,
--   u16 colour of each vertex, u16 normal of each vertex, u16 a[], b[], c[] faces,
--   [texture places: 4 f32 low and size, u16 u[], v[]].
-- `skin` names a texture; players' own machines put it on (client Surfaces).
local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Place = require(script.Parent.Place)

local Meshes = { ready = false, basics = false }

local SLICE = 0.012
local sliceStart = 0
local function breathe()
	if os.clock() - sliceStart > SLICE then
		task.wait()
		sliceStart = os.clock()
	end
end

local function unpackModel(packed: string): buffer
	local raw = EncodingService:Base64Decode(buffer.fromstring(packed))
	return EncodingService:DecompressBuffer(raw, Enum.CompressionAlgorithm.Zstd)
end

local function readPiece(b: buffer, at: number): (MeshPart, number)
	local function byte(): number
		at += 1
		return buffer.readu8(b, at - 1)
	end
	local function float(): number
		at += 4
		return buffer.readf32(b, at - 4)
	end
	local function short(): number
		at += 2
		return buffer.readu16(b, at - 2)
	end
	local function text(): string
		local length = byte()
		at += length
		return buffer.readstring(b, at - length, length)
	end
	local function vector(): Vector3
		return Vector3.new(float(), float(), float())
	end

	local name, material, rides, skin = text(), text(), text(), text()
	local flags, shine, clear = byte(), byte() / 100, byte() / 100
	local solid, glow = bit32.btest(flags, 1), bit32.btest(flags, 2)
	local light: { at: Vector3, color: Color3, range: number }? = nil
	if bit32.btest(flags, 4) then
		light = { at = vector(), color = Color3.fromRGB(byte(), byte(), byte()), range = float() }
	end
	local low, high = vector(), vector()
	local vertices, faces, colors, normals = short(), short(), short(), short()
	local center, step = (low + high) / 2, (high - low) / 65535

	local mesh = AssetService:CreateEditableMesh()
	local vertexId, colorId, normalId = table.create(vertices), table.create(colors), table.create(normals)
	for i = 0, vertices - 1 do
		local offset = at + i * 2
		local grid = Vector3.new(
			buffer.readu16(b, offset),
			buffer.readu16(b, offset + vertices * 2),
			buffer.readu16(b, offset + vertices * 4)
		)
		vertexId[i + 1] = mesh:AddVertex(low + grid * step - center)
	end
	at += vertices * 6
	for i = 1, colors do
		colorId[i] = mesh:AddColor(Color3.fromRGB(byte(), byte(), byte()), 1)
	end
	for i = 1, normals do
		local bent = Vector3.new(buffer.readi8(b, at), buffer.readi8(b, at + 1), buffer.readi8(b, at + 2))
		normalId[i] = mesh:AddNormal(bent.Unit)
		at += 3
	end
	breathe()
	local tone, bend = at, at + vertices * 2
	at += vertices * 4
	local uvId: { number } = {}
	if bit32.btest(flags, 8) then
		local spot = at + faces * 6
		local lowU, lowV = buffer.readf32(b, spot), buffer.readf32(b, spot + 4)
		local sizeU, sizeV = buffer.readf32(b, spot + 8) / 65535, buffer.readf32(b, spot + 12) / 65535
		spot += 16
		for i = 0, vertices - 1 do
			uvId[i + 1] = mesh:AddUV(
				Vector2.new(
					lowU + buffer.readu16(b, spot + i * 2) * sizeU,
					lowV + buffer.readu16(b, spot + (vertices + i) * 2) * sizeV
				)
			)
		end
		breathe()
	end
	for i = 0, faces - 1 do
		local offset = at + i * 2
		local p = buffer.readu16(b, offset)
		local q = buffer.readu16(b, offset + faces * 2)
		local r = buffer.readu16(b, offset + faces * 4)
		local face = mesh:AddTriangle(vertexId[p + 1], vertexId[q + 1], vertexId[r + 1])
		mesh:SetFaceColors(face, {
			colorId[buffer.readu16(b, tone + p * 2) + 1],
			colorId[buffer.readu16(b, tone + q * 2) + 1],
			colorId[buffer.readu16(b, tone + r * 2) + 1],
		})
		mesh:SetFaceNormals(face, {
			normalId[buffer.readu16(b, bend + p * 2) + 1],
			normalId[buffer.readu16(b, bend + q * 2) + 1],
			normalId[buffer.readu16(b, bend + r * 2) + 1],
		})
		if uvId[1] then
			mesh:SetFaceUVs(face, { uvId[p + 1], uvId[q + 1], uvId[r + 1] })
		end
		if i % 500 == 0 then
			breathe()
		end
	end
	at += faces * 6 + (if uvId[1] then 16 + vertices * 4 else 0)

	-- selene: allow(undefined_variable) -- newer than Selene's list of globals
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	mesh:Destroy()
	assert(result == Enum.CreateContentResult.Success, name .. ": " .. tostring(result))
	local part = AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = if solid
			then Enum.CollisionFidelity.PreciseConvexDecomposition
			else Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Automatic,
	})
	part.Name = name
	part.Color = Color3.new(1, 1, 1)
	part.Material = if glow then Enum.Material.Neon else (Enum.Material :: any)[material]
	part.Reflectance = shine
	part.Transparency = clear
	part.DoubleSided = not solid
	part.CastShadow = not glow
	part.Anchored = true
	part.CanCollide = solid
	part.CanQuery = solid
	part.CanTouch = false
	part:SetAttribute("Center", center)
	if skin ~= "" then
		part:SetAttribute("Skin", skin)
		CollectionService:AddTag(part, "Skin")
	end
	if rides ~= "" then
		part:SetAttribute("Rides", rides)
	end
	if light then
		local spot = Instance.new("Attachment")
		spot.Position = light.at - center
		local lamp = Instance.new("PointLight")
		lamp.Color = light.color
		lamp.Range = light.range
		lamp.Brightness = 0.9
		lamp.Shadows = false
		lamp.Parent = spot
		spot.Parent = part
	end
	return part, at
end

local function load(source: any, assets: Instance, name: string)
	local packed, nextPart = require(source[name]) :: string, 2
	while true do
		local more = source:FindFirstChild(name .. "." .. nextPart)
		if not more then
			break
		end
		packed ..= require(more) :: string
		nextPart += 1
	end
	local b = unpackModel(packed)
	local folder = Instance.new("Folder")
	folder.Name = name
	local at = 1
	for _ = 1, buffer.readu8(b, 0) do
		local part
		part, at = readPiece(b, at)
		if source.Name == "Meshes" then
			part:SetAttribute("Model", name)
			part:AddTag("Detail")
		else
			part:RemoveTag("Skin")
		end
		part.Parent = folder
	end
	folder.Parent = assets
end

-- What the Waiting Yard is made of. These come first, and a server that is only
-- a yard loads nothing else.
local BASICS = {
	figure = true,
	arms = true,
	kilnarch = true,
	firepit = true,
	lanternbush = true,
	meadow = true,
	mossoak = true,
	papertree = true,
	fern = true,
	lampbud = true,
	fallrock = true,
}

function Meshes.waitForBasics()
	while not Meshes.basics do
		task.wait(0.05)
	end
end

function Meshes.waitUntilReady()
	while not Meshes.ready do
		task.wait(0.05)
	end
end

function Meshes.start()
	local began = os.clock()
	sliceStart = began
	local assets = ReplicatedStorage:WaitForChild("Assets")
	local full, lite = (ServerStorage :: any).Meshes, (ServerStorage :: any).Lite
	local light = ReplicatedStorage:WaitForChild("Light")
	local count, variants = 0, {}
	local function batch(source: any, target: Instance, wanted: (boolean) -> boolean)
		local waiting = 0
		-- publishing a mesh yields, so the models are worked on side by side
		for _, module in source:GetChildren() do
			if string.find(module.Name, ".", 1, true) then
				continue
			end
			if not wanted(BASICS[string.match(module.Name, "^[^_]+") :: string] == true) then
				continue
			end
			waiting += 1
			task.spawn(function()
				local ok, problem = pcall(load, source, target, module.Name)
				waiting -= 1
				if ok then
					count += if target == assets then 1 else 0
					local base = string.match(module.Name, "^(.+)_%d+$")
					if base and target == assets then
						variants[base] = (variants[base] or 0) + 1
					end
				else
					-- the plain shapes stand in for a model that did not load
					warn("[Meshes] " .. module.Name .. ": " .. tostring(problem))
				end
			end)
		end
		while waiting > 0 do
			task.wait()
		end
		for base, amount in variants do
			assets:SetAttribute(base, amount)
		end
	end
	if Place.hasLobby then
		batch(full, assets, function(basic)
			return basic
		end)
		Meshes.basics = true
		assets:SetAttribute("Basics", true)
	end
	-- the light ones come along at the same time: a phone should not have to
	-- draw the full island first
	task.spawn(function()
		batch(lite, light, function(basic)
			return basic or Place.hasIsland
		end)
		light:SetAttribute("Ready", true)
		print(string.format("[Meshes] light ones after %.1fs", os.clock() - began))
	end)
	if Place.hasIsland then
		batch(full, assets, function(basic)
			return not (basic and Place.hasLobby)
		end)
	end
	assets:SetAttribute("Ready", true)
	Meshes.ready = true
	print(string.format("[Meshes] %d models in %.1fs", count, os.clock() - began))
end

return Meshes
