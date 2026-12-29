--!strict
-- Pure description of the world: region layout, height field, surface materials
-- and lava. No Roblox instances here, so tests and the Blender preview can use it.
local Config = require("./Config")

local SEED = Config.World.Seed
local WorldDef = {}

export type Region = { id: string, name: string, tagline: string, x: number, z: number, r: number }
export type Site = { id: string, name: string, x: number, z: number, r: number, h: number, region: string }

WorldDef.Regions = {
	{
		id = "paperwood",
		name = "The Paperwood",
		tagline = "Every leaf was a letter once",
		x = -560,
		z = 380,
		r = 520,
	},
	{
		id = "stacks",
		name = "The Stacks",
		tagline = "Hold the rope. Trust the wind",
		x = -560,
		z = -540,
		r = 460,
	},
	{
		id = "slagmarch",
		name = "The Slagmarch",
		tagline = "Walk on what already cooled",
		x = 260,
		z = -60,
		r = 420,
	},
	{
		id = "greatkiln",
		name = "The Great Kiln",
		tagline = "It made you. It is going out",
		x = 420,
		z = -620,
		r = 330,
	},
	{
		id = "saltmirror",
		name = "The Saltmirror",
		tagline = "The sky keeps its twin here",
		x = 560,
		z = 600,
		r = 500,
	},
} :: { Region }

-- Flattened places. h is the ground height at the centre.
WorldDef.Sites = {
	{ id = "coolingbed", name = "The Cooling Bed", x = -820, z = 620, r = 46, h = 30, region = "paperwood" },
	{ id = "hearthloom", name = "Hearthloom", x = -560, z = 400, r = 92, h = 34, region = "paperwood" },
	{
		id = "letterfall",
		name = "Letterfall Hollow",
		x = -330,
		z = 610,
		r = 40,
		h = 18,
		region = "paperwood",
	},
	{ id = "clinkerrest", name = "Clinker Rest", x = 200, z = 20, r = 96, h = 62, region = "slagmarch" },
	{ id = "glassgarden", name = "The Glass Garden", x = 470, z = 90, r = 44, h = 44, region = "slagmarch" },
	{ id = "highline", name = "Highline Camp", x = -430, z = -300, r = 54, h = 70, region = "stacks" },
	{ id = "bellstack", name = "The Bell Stack", x = -640, z = -640, r = 44, h = 236, region = "stacks" },
	{ id = "hullhaven", name = "Hullhaven", x = 420, z = 440, r = 84, h = 8, region = "saltmirror" },
	{ id = "sunkenkiln", name = "The Sunken Kiln", x = 760, z = 760, r = 50, h = -46, region = "saltmirror" },
	{ id = "kilnmouth", name = "The Kiln Mouth", x = 330, z = -400, r = 38, h = 120, region = "greatkiln" },
	{
		id = "firingfloor",
		name = "The Firing Floor",
		x = 420,
		z = -620,
		r = 84,
		h = 176,
		region = "greatkiln",
	},
} :: { Site }

local function smooth(a: number, b: number, v: number): number
	local t = math.clamp((v - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
WorldDef.smooth = smooth

local function noise(x: number, z: number, scale: number, salt: number): number
	return math.noise(x / scale + SEED * 0.013, z / scale - SEED * 0.007, salt)
end

local function fbm(x: number, z: number, scale: number, salt: number): number
	return noise(x, z, scale, salt)
		+ noise(x, z, scale * 0.47, salt + 9) * 0.5
		+ noise(x, z, scale * 0.21, salt + 21) * 0.22
end

local function dist(x: number, z: number, cx: number, cz: number): number
	return math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
end

-- Lava runs out of the kiln mouth and down the terraces.
WorldDef.LavaPaths = {
	{ { 330, -470 }, { 270, -360 }, { 330, -250 }, { 300, -150 }, { 370, -50 }, { 350, 60 }, { 400, 170 } },
	{ { 300, -150 }, { 160, -130 }, { 60, -60 }, { 40, 60 } },
	{ { 560, -520 }, { 610, -380 }, { 560, -250 }, { 610, -130 } },
}

local function segmentDistance(px: number, pz: number, a: { number }, b: { number }): number
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local t = math.clamp(((px - a[1]) * dx + (pz - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
	return dist(px, pz, a[1] + dx * t, a[2] + dz * t)
end

function WorldDef.lavaDistance(x: number, z: number): number
	if x < -40 or x > 720 or z < -560 or z > 260 then
		return math.huge
	end
	local wob = noise(x, z, 38, 4) * 9
	local best = math.huge
	for _, path in WorldDef.LavaPaths do
		for i = 1, #path - 1 do
			best = math.min(best, segmentDistance(x + wob, z - wob, path[i], path[i + 1]))
		end
	end
	return best
end

-- Flat-topped rock columns. Deterministic positions, no random state.
local columns: { { x: number, z: number, r: number, h: number } } = {}
for i = 1, 26 do
	local a = i * 2.39996
	local d = 60 + 74 * math.sqrt(i)
	local x, z = -600 + math.cos(a) * d, -590 + math.sin(a) * d
	local r = 20 + (i * 37 % 23)
	table.insert(columns, { x = x, z = z, r = r, h = 120 + (i * 53 % 130) })
end
table.insert(columns, { x = -640, z = -640, r = 54, h = 236 })
WorldDef.Columns = columns

function WorldDef.regionWeights(x: number, z: number): ({ [string]: number }, number)
	local weights, total = {}, 0
	for _, region in WorldDef.Regions do
		local d = dist(x, z, region.x, region.z) + noise(x, z, 140, 2) * 60
		local w = (1 - smooth(region.r * 0.55, region.r * 1.25, d))
		weights[region.id] = w
		total += w
	end
	return weights, total
end

function WorldDef.regionAt(x: number, z: number): string
	local best, bestScore = "paperwood", math.huge
	for _, region in WorldDef.Regions do
		local score = dist(x, z, region.x, region.z) / region.r
		if score < bestScore then
			best, bestScore = region.id, score
		end
	end
	return best
end

local RAW: { [string]: (number, number) -> number } = {
	paperwood = function(x, z)
		local creek = math.abs(noise(x, z, 240, 6))
		return 30 + fbm(x, z, 210, 1) * 34 - (1 - smooth(0, 0.07, creek)) * 20
	end,
	stacks = function(x, z)
		local h = 34 + fbm(x, z, 130, 3) * 26
		for _, c in columns do
			local d = dist(x, z, c.x, c.z) + noise(x, z, 17, 5) * 5
			if d < c.r + 9 then
				h = math.max(h, 34 + (c.h - 34) * (1 - smooth(c.r, c.r + 9, d)))
			end
		end
		return h
	end,
	slagmarch = function(x, z)
		-- Terraces, like cooled pours stacked on each other.
		local base = 58 - (z + 60) * 0.09 + fbm(x, z, 170, 7) * 34
		local step = 11
		local k = math.floor(base / step)
		return (k + smooth(0.62, 1, base / step - k)) * step
	end,
	greatkiln = function(x, z)
		local d = dist(x, z, 420, -620)
		local ridge = math.abs(noise(x, z, 60, 8)) * 26
		local cone = 40 + 270 * (1 - smooth(96, 330, d)) ^ 1.25
		local bowl = 176 + smooth(84, 118, d) * 150
		return math.min(cone + ridge * smooth(110, 180, d), if d < 126 then bowl else math.huge)
	end,
	saltmirror = function(x, z)
		local flats = 3 + fbm(x, z, 120, 11) * 9
		local deep = smooth(130, 330, dist(x, z, 470, 460))
		local reef = math.max(0, noise(x, z, 46, 12)) * 34
		return flats - deep * 50 + reef * deep
	end,
}

function WorldDef.heightAt(x: number, z: number): number
	local weights, total = WorldDef.regionWeights(x, z)
	local h = 0
	if total > 0.001 then
		for id, w in weights do
			if w > 0 then
				h += RAW[id](x, z) * (w / total)
			end
		end
	end
	local wild = 26 + fbm(x, z, 190, 14) * 30
	local cover = math.clamp(total, 0, 1)
	h = h * cover + wild * (1 - cover)

	-- The world ends in open sea.
	local edge = math.max(math.abs(x), math.abs(z)) + noise(x, z, 90, 15) * 50
	h = h + (-70 - h) * smooth(860, 990, edge)

	for _, site in WorldDef.Sites do
		local d = dist(x, z, site.x, site.z)
		if d < site.r * 1.6 then
			h = h + (site.h - h) * (1 - smooth(site.r, site.r * 1.6, d))
		end
	end

	-- A walkable switchback up the south face of the kiln.
	local ramp = segmentDistance(x, z, { 330, -400 }, { 405, -540 })
	if ramp < 26 then
		local t = math.clamp((z + 400) / -140, 0, 1)
		h = h + (120 + 56 * t - h) * (1 - smooth(12, 26, ramp))
	end

	local lava = WorldDef.lavaDistance(x, z)
	if lava < 16 then
		h -= 7 * (1 - smooth(6, 16, lava))
	end
	return h
end

function WorldDef.isLava(x: number, z: number): boolean
	return WorldDef.lavaDistance(x, z) < 8
end

function WorldDef.materialAt(x: number, z: number, h: number, slope: number): string
	if WorldDef.isLava(x, z) then
		return "CrackedLava"
	end
	local region = WorldDef.regionAt(x + noise(x, z, 40, 16) * 40, z)
	local n = noise(x, z, 34, 17)
	if h < 5 and region ~= "saltmirror" then
		return "Sand"
	end
	if region == "paperwood" then
		return if slope > 1.3
			then "Rock"
			elseif n > 0.28 then "LeafyGrass"
			elseif n < -0.32 then "Ground"
			else "Grass"
	elseif region == "stacks" then
		return if slope > 1.1 then "Sandstone" elseif n > 0.1 then "Grass" else "Limestone"
	elseif region == "slagmarch" then
		return if slope > 0.9 then "Basalt" elseif n > 0.2 then "Slate" else "Basalt"
	elseif region == "greatkiln" then
		return if slope > 1.4 then "Rock" elseif n > 0.1 then "Basalt" else "Slate"
	end
	return if h < -8 then "Sand" elseif n > 0 then "Salt" else "Sand"
end

function WorldDef.site(id: string): Site
	for _, site in WorldDef.Sites do
		if site.id == id then
			return site
		end
	end
	error("unknown site " .. id)
end

return WorldDef
