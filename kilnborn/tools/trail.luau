-- lune run tools/trail : finds ground for chapter 4, sleeping snailhouses and a
-- line of fires a child can walk between. Paste the result into WorldDef.Trail.
local World = require("../src/shared/WorldDef")
local function slope(x, z)
	local h = World.heightAt(x, z)
	return math.max(math.abs(World.heightAt(x + 4, z) - h), math.abs(World.heightAt(x, z + 4) - h)) / 4
end
local function flat(x, z, r)
	for a = 0, 300, 60 do
		local px, pz = x + math.cos(math.rad(a)) * r, z + math.sin(math.rad(a)) * r
		if
			World.heightAt(px, pz) < 3
			or math.abs(World.heightAt(px, pz) - World.heightAt(x, z)) > r * 0.3
		then
			return false
		end
	end
	return true
end
local function walk(a, b)
	local worst, low = 0, math.huge
	for t = 0, 1, 0.02 do
		local x, z = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
		worst, low = math.max(worst, slope(x, z)), math.min(low, World.heightAt(x, z))
	end
	return worst, low
end
local best, bestScore
local home = { -804, 610 }
math.randomseed(9)
for _ = 1, 20000 do
	local spots, ok = { home }, true
	local turn = math.random() * math.pi * 2
	for i = 1, 3 do
		local last = spots[#spots]
		turn += (math.random() - 0.5) * 1.5
		local gap = 95 + math.random() * 30
		local spot =
			{ math.floor(last[1] + math.cos(turn) * gap), math.floor(last[2] + math.sin(turn) * gap) }
		if
			math.max(math.abs(spot[1]), math.abs(spot[2])) > 850
			or World.regionAt(spot[1], spot[2]) ~= "paperwood"
			or not flat(spot[1], spot[2], 8)
		then
			ok = false
			break
		end
		local worst, low = walk(last, spot)
		if worst > 0.75 or low < 3 then
			ok = false
			break
		end
		table.insert(spots, spot)
	end
	if ok then
		local score = 0
		for i = 1, 3 do
			score += (walk(spots[i], spots[i + 1]))
		end
		-- the walk must lead somewhere, not back to the start
		score -= math.sqrt((spots[4][1] - home[1]) ^ 2 + (spots[4][2] - home[2]) ^ 2) / 300
		if not bestScore or score < bestScore then
			best, bestScore = spots, score
		end
	end
end
if not best then
	print("no trail")
	return
end
for i = 4, 1, -1 do
	print("fire", best[i][1], best[i][2], "h", math.floor(World.heightAt(best[i][1], best[i][2])))
end
local first, shells = best[4], {}
for a = 0, 359, 3 do
	for d = 60, 190, 6 do
		local x, z =
			math.floor(first[1] + math.cos(math.rad(a)) * d), math.floor(first[2] + math.sin(math.rad(a)) * d)
		local far = math.max(math.abs(x), math.abs(z)) < 860
			and World.regionAt(x, z) == "paperwood"
			and flat(x, z, 9)
		for _, other in shells do
			far = far and (other[1] - x) ^ 2 + (other[2] - z) ^ 2 > 52 ^ 2
		end
		for i = 1, 3 do
			far = far and (best[i][1] - x) ^ 2 + (best[i][2] - z) ^ 2 > 44 ^ 2
		end
		for _, site in World.Sites do
			far = far and (site.x - x) ^ 2 + (site.z - z) ^ 2 > (site.r + 16) ^ 2
		end
		if far and #shells < 4 then
			local worst, low = walk({ x, z }, first)
			if worst < 1.2 and low > 3 then
				table.insert(shells, { x, z })
				print("shell", x, z, "steepest", string.format("%.2f", worst), "gap", d)
			end
		end
	end
end
