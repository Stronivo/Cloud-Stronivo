--!strict
--!native
--!optimize 2
-- Puts the painted textures (blender/textures.py) on the models. Images made at
-- run time stay on the machine that made them, so every player builds their own
-- from the packed strings in ReplicatedStorage.Textures.
--
-- Each string is base64 over zstd over: u8 planes, then per plane
--   char kind (r g b a colour, x y normal, s roughness, m metal), u8 bits, u16 width,
--   u16 height, one byte a pixel: the change from the pixel to its left (the
--   first of a row: from the one above).
--
-- Leaves are cut out along the picture's outline. Everything else keeps the
-- colours of the mesh and gets dirt, wear and relief laid over it.
local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Quality = require(script.Parent.Parent.Quality)

local Surfaces = {
	ready = false,
	progress = 0,
	pictures = {} :: { [string]: Content }, -- plain pictures, by name
}

local CUT = { canopy = true, under = true }
local ORDER = {
	"canopy",
	"clay",
	"bark",
	"glaze",
	"cloth",
	"gold",
	"under",
	"rock",
	"wood",
	"weave",
	"brick",
	"skin",
	"fur",
}
local looks: { [string]: SurfaceAppearance } = {}
-- selene: allow(unused_variable)
local images: { EditableImage } = {} -- kept, or the pictures would be collected

type Plane = { width: number, height: number, at: number, scale: number }

local function decode(packed: string): (buffer, { [string]: Plane })
	local b = EncodingService:DecompressBuffer(
		EncodingService:Base64Decode(buffer.fromstring(packed)),
		Enum.CompressionAlgorithm.Zstd
	)
	local planes, at = {}, 1
	for _ = 1, buffer.readu8(b, 0) do
		local kind, bits = buffer.readstring(b, at, 1), buffer.readu8(b, at + 1)
		local width, height = buffer.readu16(b, at + 2), buffer.readu16(b, at + 4)
		planes[kind] =
			{ width = width, height = height, at = at + 6, scale = 255 / (bit32.lshift(1, bits) - 1) }
		at += 6 + width * height
	end
	return b, planes
end

local SLICE = 0.05 -- the loading screen is up, so only its bar has to move
local sliceStart = 0
local function breathe()
	if os.clock() - sliceStart > SLICE then
		task.wait()
		sliceStart = os.clock()
	end
end

-- Undoes the differences and writes one channel of an RGBA picture.
-- `skip` keeps every second or fourth pixel only.
local function fill(b: buffer, plane: Plane, out: buffer, channel: number, skip: number)
	local width, from, scale = plane.width, plane.at, plane.scale
	local above = 0
	if skip > 1 then
		local across = width // skip
		for y = 0, plane.height - 1 do
			local row = from + y * width
			above = bit32.band(above + buffer.readu8(b, row), 255)
			if y % skip == 0 then
				local value, to = above, (y // skip) * across * 4 + channel
				buffer.writeu8(out, to, value * scale)
				for x = 1, width - 1 do
					value = bit32.band(value + buffer.readu8(b, row + x), 255)
					if x % skip == 0 then
						buffer.writeu8(out, to + x // skip * 4, value * scale)
					end
				end
			end
			if y % 16 == 15 then
				breathe()
			end
		end
		return
	end
	for y = 0, plane.height - 1 do
		local row = from + y * width
		above = bit32.band(above + buffer.readu8(b, row), 255)
		local value, to = above, y * width * 4 + channel
		buffer.writeu8(out, to, value * scale)
		for x = 1, width - 1 do
			value = bit32.band(value + buffer.readu8(b, row + x), 255)
			buffer.writeu8(out, to + x * 4, value * scale)
		end
		if y % 16 == 15 then
			breathe()
		end
	end
end

local function picture(b: buffer, channels: { Plane | number }, shrink: number?): Content
	local skip = shrink or 1
	local size: Vector2? = nil
	for _, channel in channels do
		if type(channel) == "table" then
			size = Vector2.new(channel.width // skip, channel.height // skip)
		end
	end
	assert(size, "a picture needs a plane")
	local out = buffer.create(size.X * size.Y * 4)
	buffer.fill(out, 0, 255)
	for i, channel in channels do
		if type(channel) == "table" then
			fill(b, channel, out, i - 1, skip)
		end
	end
	local image = AssetService:CreateEditableImage({ Size = size })
	assert(image, "no memory for a texture")
	image:WritePixelsBuffer(Vector2.zero, size, out)
	table.insert(images, image)
	-- selene: allow(undefined_variable) -- newer than Selene's list of globals
	return Content.fromObject(image)
end

local function unpack(name: string): (buffer, { [string]: Plane })
	local folder = (ReplicatedStorage :: any):WaitForChild("Textures")
	local first = assert(folder:WaitForChild(name, 20), "not in the game")
	local packed, nextPart = require(first) :: string, 2
	while folder:FindFirstChild(name .. "." .. nextPart) do
		packed ..= require(folder[name .. "." .. nextPart]) :: string
		nextPart += 1
	end
	return decode(packed)
end

local function make(name: string, light: boolean): SurfaceAppearance
	local b, p = unpack(name)
	local maps: { [string]: Content } = {
		ColorMap = picture(b, { p.r, p.g, p.b, p.a }, if light then 2 else 1),
	}
	if not light then
		-- relief and shine are three quarters of the memory
		maps.NormalMap = picture(b, { p.x, p.y, 255, 255 })
		maps.RoughnessMap = picture(b, { p.s, p.s, p.s, 255 })
	end
	if p.m then
		maps.MetalnessMap = picture(b, { p.m, p.m, p.m, 255 })
	end
	local look = AssetService:CreateSurfaceAppearanceAsync(maps :: any)
	look.AlphaMode = if CUT[name] then Enum.AlphaMode.Transparency else Enum.AlphaMode.Overlay
	return look
end

local function wear(part: Instance)
	local skin = part:GetAttribute("Skin")
	local look = type(skin) == "string" and looks[skin]
	if look and part:IsA("MeshPart") and not part:FindFirstChildOfClass("SurfaceAppearance") then
		look:Clone().Parent = part
	end
end

-- A plain picture by name, for screens and flat faces.
function Surfaces.paint(name: string): Content
	local made = Surfaces.pictures[name]
	if not made then
		local b, p = unpack(name)
		made = picture(b, { p.r, p.g, p.b, p.a or 255 })
		Surfaces.pictures[name] = made
	end
	return made
end

function Surfaces.start()
	local light = Quality.settled() -- a later change of mind counts from the next visit
	local began = os.clock()
	for i, name in ORDER do
		local ok, result = pcall(make, name, light)
		if ok then
			looks[name] = result
		else
			-- the plain colours stand in for a texture that did not load
			warn("[Surfaces] " .. name .. ": " .. tostring(result))
		end
		Surfaces.progress = i / #ORDER
	end
	for _, name in { "foam", "chart" } do
		local painted, problem = pcall(Surfaces.paint, name)
		if not painted then
			warn(`[Surfaces] {name}: {problem}`)
		end
	end
	CollectionService:GetInstanceAddedSignal("Skin"):Connect(wear)
	for i, part in CollectionService:GetTagged("Skin") do
		wear(part)
		if i % 200 == 0 then
			task.wait()
		end
	end
	Surfaces.ready = true
	print(
		string.format(
			"[Surfaces] %s textures in %.1fs",
			if light then "light" else "full",
			os.clock() - began
		)
	)
end

return Surfaces
