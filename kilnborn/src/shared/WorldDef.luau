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

-- Where the main menu looks out from.
WorldDef.Vista = { -250, 95, 150 }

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
	{
		id = "dryingshelf",
		name = "The Drying Shelf",
		x = 800,
		z = 60,
		r = 58,
		h = 96,
		region = "saltmirror",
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
	{ { 330, -470 }, { 220, -440 }, { 130, -350 }, { 50, -270 }, { 20, -170 } },
	{ { 330, -470 }, { 270, -360 }, { 330, -250 }, { 300, -150 }, { 370, -50 }, { 350, 60 }, { 400, 170 } },
	{ { 300, -150 }, { 160, -130 }, { 60, -60 }, { 40, 60 } },
	{ { 560, -520 }, { 610, -380 }, { 560, -250 }, { 610, -130 } },
}

-- Channels of sea water between the lands. They meet the coast at both ends.
WorldDef.Rivers = {
	{ { -260, -110 }, { -150, -300 }, { -60, -480 }, { -20, -700 }, { -60, -1010 } },
	{ { -260, -110 }, { -420, -70 }, { -600, -10 }, { -780, 40 }, { -1010, 70 } },
	{
		{ -260, -110 },
		{ -190, 50 },
		{ -160, 210 },
		{ -150, 390 },
		{ -110, 570 },
		{ -50, 770 },
		{ -30, 1010 },
	},
	{ { -150, 390 }, { 40, 310 }, { 230, 255 }, { 420, 262 }, { 620, 240 }, { 900, 250 } },
}

-- Small steep islands out at sea: x, z, radius, height.
WorldDef.Islets = {
	{ 650, 400, 40, 34 },
	{ 716, 540, 30, 26 },
	{ 600, 690, 46, 40 },
	{ 550, 860, 42, 34 },
	{ 890, 590, 48, 46 },
	{ 890, 390, 34, 28 },
	{ 440, 740, 32, 24 },
	{ 290, 690, 48, 36 },
	{ 180, 850, 38, 30 },
	{ 330, 920, 30, 22 },
	{ 690, 900, 34, 28 },
	{ 915, 850, 40, 34 },
	{ -240, 900, 36, 30 },
	{ -520, 925, 42, 38 },
	{ -950, 330, 34, 30 },
	{ -940, -170, 40, 44 },
	{ 150, -935, 40, 52 },
	{ 760, -900, 46, 60 },
	{ 930, -420, 44, 48 },
	{ 925, -190, 34, 36 },
} :: { { number } }

-- Islands in the air: x, z, height of the top, radius, depth of the rock below.
WorldDef.Isles = {
	{ x = -210, z = -790, y = 300, r = 66, depth = 84 },
	{ x = -70, z = -620, y = 344, r = 44, depth = 62 },
	{ x = 110, z = -800, y = 392, r = 74, depth = 96 },
	{ x = -360, z = -900, y = 330, r = 56, depth = 70 },
	{ x = -470, z = -740, y = 382, r = 50, depth = 72 },
	{ x = -790, z = -830, y = 336, r = 60, depth = 78 },
	{ x = -890, z = -560, y = 356, r = 48, depth = 66 },
	{ x = -700, z = -430, y = 330, r = 40, depth = 54 },
	{ x = -370, z = -560, y = 340, r = 58, depth = 80 },
	{ x = -210, z = -440, y = 262, r = 38, depth = 52 },
	{ x = -260, z = -260, y = 206, r = 30, depth = 40 },
	{ x = -712, z = -140, y = 196, r = 28, depth = 38 },
	{ x = 690, z = -850, y = 430, r = 60, depth = 84 },
	{ x = 850, z = -700, y = 372, r = 44, depth = 60 },
	{ x = 900, z = -330, y = 300, r = 34, depth = 46 },
} :: { { x: number, z: number, y: number, r: number, depth: number } }

-- Walkable spans: ends on the ground, and how far the middle hangs down.
WorldDef.Bridges = {
	{ from = { -196, 201 }, to = { -119, 214 }, sag = 5 }, -- Paperwood to the Slagmarch
	{ from = { -479, -60 }, to = { -489, 8 }, sag = 5 }, -- the Stacks to the Paperwood
	{ from = { 324, 223 }, to = { 355, 359 }, sag = 4 }, -- the Slagmarch to the Saltmirror
	{ from = { 515, 89 }, to = { 721, 64 }, sag = 12 }, -- the Glass Garden to the Drying Shelf
} :: { { from: { number }, to: { number }, sag: number } }

-- The raft village west of Hullhaven.
WorldDef.DeckHeight = 5
WorldDef.Decks = {
	{ 317, 572 },
	{ 289, 528 },
	{ 252, 491 },
	{ 260, 440 },
	{ 251, 385 },
	{ 287, 347 },
	{ 316, 303 },
} :: { { number } }
WorldDef.DeckLinks = {
	{ deck = 2, shore = { 337, 496 } },
	{ deck = 6, shore = { 341, 385 } },
}

-- Rising air: over lava and along sunny rock. x, z, radius, height it reaches.
WorldDef.Drafts = {
	{ x = 130, z = -350, r = 34, top = 330 },
	{ x = 300, z = -150, r = 38, top = 300 },
	{ x = 560, z = -250, r = 34, top = 320 },
	{ x = 40, z = -20, r = 28, top = 250 },
	{ x = 350, z = 60, r = 28, top = 240 },
	{ x = 330, z = -450, r = 30, top = 400 },
	{ x = -352, z = -352, r = 30, top = 330 },
	{ x = -560, z = -400, r = 30, top = 360 },
	{ x = -760, z = -680, r = 32, top = 390 },
	{ x = -520, z = -700, r = 30, top = 390 },
	{ x = -250, z = -120, r = 28, top = 260 },
	{ x = -700, z = 480, r = 30, top = 230 },
} :: { { x: number, z: number, r: number, top: number } }

-- Chapter 4: snailhouses asleep in the wood, and the fires that lead home from
-- there. tools/trail finds ground a child can walk on.
WorldDef.Trail = {
	shells = { { -658, 813 }, { -728, 754 }, { -552, 818 }, { -489, 797 } },
	crying = { 1, 3, 4 }, -- those near enough to the first fire
	fires = { { -606, 843 }, { -685, 765 }, { -732, 672 }, { -804, 610 } }, -- the last one is home
} :: { shells: { { number } }, crying: { number }, fires: { { number } } }

-- Osier's Line: rings to fly through in order. tools/course finds clear air.
WorldDef.Course = {
	reach = 17, -- how near the middle counts as through
	rings = {
		{ -400, 118, -372 },
		{ -465, 185, -443 },
		{ -640, 190, -470 },
		{ -760, 230, -590 },
		{ -690, 278, -740 },
		{ -540, 235, -790 },
		{ -440, 180, -640 },
		{ -424, 120, -429 },
	} :: { { number } },
	medals = { -- seconds, best first
		{ id = "gold", name = "Gold", time = 25, shards = 200 },
		{ id = "silver", name = "Silver", time = 32, shards = 100 },
		{ id = "copper", name = "Copper", time = 50, shards = 60 },
	},
}

-- Where the light trees grow.
WorldDef.Grove = { x = -770, z = 200, r = 150 }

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

-- Distance to the nearest walkway, so nothing grows in the way.
function WorldDef.bridgeDistance(x: number, z: number): number
	local best = math.huge
	for _, bridge in WorldDef.Bridges do
		best = math.min(best, segmentDistance(x, z, bridge.from, bridge.to))
	end
	for _, link in WorldDef.DeckLinks do
		best = math.min(best, segmentDistance(x, z, WorldDef.Decks[link.deck], link.shore))
	end
	return best
end

-- How strongly the air rises here, 0 to 1.
function WorldDef.draftAt(x: number, y: number, z: number): number
	for _, draft in WorldDef.Drafts do
		local d = dist(x, z, draft.x, draft.z)
		if d < draft.r and y < draft.top then
			return (1 - smooth(draft.r * 0.55, draft.r, d)) * (1 - smooth(draft.top - 40, draft.top, y))
		end
	end
	return 0
end

function WorldDef.riverDistance(x: number, z: number): number
	local wx = x + noise(x, z, 170, 31) * 74 + noise(x, z, 60, 35) * 20
	local wz = z + noise(x, z, 170, 32) * 74 + noise(x, z, 60, 36) * 20
	local best = math.huge
	for _, path in WorldDef.Rivers do
		for i = 1, #path - 1 do
			best = math.min(best, segmentDistance(wx, wz, path[i], path[i + 1]))
		end
	end
	return best
end

-- Surface of a floating island, or nil beyond its rim: top and underside.
function WorldDef.isleAt(
	isle: { x: number, z: number, y: number, r: number, depth: number, flat: number? },
	x: number,
	z: number
): (number?, number?)
	local d = dist(x, z, isle.x, isle.z) / (isle.r * (1 + noise(x, z, 42, isle.r) * 0.34))
	if d >= 1 then
		return nil, nil
	end
	local rough = if isle.flat then smooth(isle.flat, isle.flat + 16, dist(x, z, isle.x, isle.z)) else 1
	local top = isle.y + (fbm(x, z, 60, 33) * 7 - smooth(0.7, 1, d) * 6) * rough
	local spikes = 0.62 + math.abs(noise(x, z, 15, 34)) * 1.2
	return top, isle.y - 6 - isle.depth * (1 - d) ^ 0.8 * spikes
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
		-- Green tablelands with cliffs, cut by shallow valleys.
		local high = fbm(x, z, 230, 40)
		local shelf = smooth(0.1, 0.19, high) * 34 + smooth(0.4, 0.5, high) * 30
		return 28 + fbm(x, z, 210, 1) * 22 + shelf - (1 - smooth(0, 0.16, creek)) * 12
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
		-- hollow flanks with gullies running down from the rim
		local flank = math.clamp((d - 116) / 300, 0, 1)
		local ax, az = (x - 420) / math.max(d, 1), (z + 620) / math.max(d, 1)
		local gully = math.noise(ax * 4.3 + 9, az * 4.3, 3) * 46 * math.sin(math.pi * flank)
		local cone = 44 + 380 * (1 - flank) ^ 2.1 + gully
		local bowl = 176 + smooth(84, 122, d) * 250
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

	-- Cliffs all round, then open sea with islets in it.
	local reach = math.max(math.max(math.abs(x), math.abs(z)), math.sqrt(x * x + z * z) * 0.84)
	local edge = reach + noise(x, z, 260, 15) * 210 + noise(x, z, 48, 18) * 26
	h = h + (-60 - h) * smooth(850, 905, edge)
	for _, islet in WorldDef.Islets do
		local d = dist(x, z, islet[1], islet[2]) + noise(x, z, 24, 19) * 14
		if d < islet[3] then
			local top = islet[4] + fbm(x, z, 40, 20) * 7
			h = math.max(h, -40 + (top + 40) * (1 - smooth(islet[3] * 0.6, islet[3], d)))
		end
	end
	local river = WorldDef.riverDistance(x, z)
	if river < 38 and h > -9 then
		local bed = 16 + noise(x, z, 110, 37) * 16
		h = h + (-9 - h) * (1 - smooth(bed, bed + 20, river))
	end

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
	if lava < 18 then
		h -= 7 * (1 - smooth(8, 18, lava))
	end
	return h
end

function WorldDef.isLava(x: number, z: number): boolean
	return WorldDef.lavaDistance(x, z) < 10
end

function WorldDef.materialAt(x: number, z: number, h: number, slope: number): string
	if WorldDef.isLava(x, z) then
		return "CrackedLava"
	end
	local region = WorldDef.regionAt(x + noise(x, z, 40, 16) * 40, z)
	local n = noise(x, z, 34, 17)
	if h < 4 and region ~= "saltmirror" then
		return "Sand"
	end
	if region == "paperwood" then
		return if slope > 1.3
			then "Rock"
			elseif n > 0.12 then "LeafyGrass"
			elseif n < -0.42 then "Ground"
			else "Grass"
	elseif region == "stacks" then
		return if slope > 1.1 then "Sandstone" elseif n > -0.2 then "Grass" else "Limestone"
	elseif region == "slagmarch" then
		return if slope > 0.9 then "Basalt" elseif n > 0.2 then "Slate" else "Basalt"
	elseif region == "greatkiln" then
		return if slope > 1.4 then "Rock" elseif n > 0.1 then "Basalt" else "Slate"
	end
	if h > 13 and dist(x, z, 800, 60) > 130 then
		return if slope > 1.2 then "Limestone" elseif n > 0 then "LeafyGrass" else "Grass"
	elseif h > 13 then
		return if slope > 1 then "Limestone" elseif n > 0.25 then "Grass" else "Sandstone"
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
