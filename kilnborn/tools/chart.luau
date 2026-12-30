-- Writes the island as numbers for blender/chart.py, which paints the map.
-- Run: lune run tools/chart out.json
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local W = require("../src/shared/WorldDef")
local S = require("../src/shared/Settlements")

local N, STEP = 681, 3
local names, index = {}, {}
local heights, kinds = table.create(N * N), table.create(N * N)
for j = 0, N - 1 do
	for i = 0, N - 1 do
		local x, z = -1020 + i * STEP, -1020 + j * STEP
		local h = W.heightAt(x, z)
		local s = math.sqrt((W.heightAt(x + 4, z) - h) ^ 2 + (W.heightAt(x, z + 4) - h) ^ 2) / 4
		local m = W.materialAt(x, z, h, s)
		if not index[m] then
			table.insert(names, m)
			index[m] = #names
		end
		table.insert(heights, math.floor(h * 10 + 0.5) / 10)
		table.insert(kinds, index[m] - 1)
	end
end

local isles = {}
for _, isle in W.Isles do
	local cells, reach = {}, math.ceil(isle.r * 1.35 / 4)
	for a = -reach, reach do
		for b = -reach, reach do
			local x, z = isle.x + a * 4, isle.z + b * 4
			local top, bottom = W.isleAt(isle, x, z)
			if top then
				table.insert(cells, { x, z, top, bottom })
			end
		end
	end
	table.insert(isles, cells)
end

local houses = {}
for id, props in S.Sites do
	local site = W.site(id)
	for _, prop in props do
		local spots = {}
		if prop.at then
			table.insert(spots, prop.at)
		elseif prop.ring then
			for i = 1, prop.ring[1] do
				local a = math.rad(prop.ring[3] + (i - 1) * 360 / prop.ring[1])
				table.insert(spots, { math.cos(a) * prop.ring[2], math.sin(a) * prop.ring[2] })
			end
		end
		for _, spot in spots do
			local x, z = site.x + spot[1], site.z + spot[2]
			table.insert(houses, { prop.prop, x, z, W.heightAt(x, z), prop.scale or 1 })
		end
	end
end

local regions = {}
for z = -1000, 1000, 40 do
	for x = -1000, 1000, 40 do
		table.insert(regions, W.regionAt(x, z))
	end
end
fs.writeFile(
	process.args[1],
	serde.encode("json", {
		n = N,
		step = STEP,
		names = names,
		heights = heights,
		kinds = kinds,
		isles = isles,
		houses = houses,
		regions = regions,
		bridges = W.Bridges,
		decks = W.Decks,
		grove = W.Grove,
	})
)
