-- lune run tools/course : looks for clear air near each wished-for ring of
-- Osier's Line and prints the rings to paste into WorldDef.Course.
local World = require("../src/shared/WorldDef")
local WISH = {
	{ -400, 118, -372 },
	{ -500, 150, -470 },
	{ -640, 190, -470 },
	{ -760, 230, -590 },
	{ -690, 278, -740 },
	{ -540, 235, -790 },
	{ -440, 180, -640 },
	{ -440, 120, -430 },
}
local function free(x, y, z, room)
	for a = 0, 315, 45 do
		for _, d in { 0, room * 0.5, room } do
			local px, pz = x + math.cos(math.rad(a)) * d, z + math.sin(math.rad(a)) * d
			if y - World.heightAt(px, pz) < room then
				return false
			end
			for _, isle in World.Isles do
				local top, under = World.isleAt(isle, px, pz)
				if top and under and y > under - room - 6 and y < top + room + 14 then
					return false
				end
			end
		end
	end
	return true
end
local function open(a, b)
	for t = 0, 1, 0.04 do
		if not free(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, 11) then
			return false
		end
	end
	return true
end
math.randomseed(4)
local last, total = nil, 0
for i, wish in WISH do
	local best, bestGap
	for try = 1, 900 do
		local reach = try / 9
		local spot = {
			math.floor(wish[1] + (math.random() - 0.5) * reach),
			math.floor(wish[2] + (math.random() - 0.5) * reach * 0.8),
			math.floor(wish[3] + (math.random() - 0.5) * reach),
		}
		local gap = math.abs(spot[1] - wish[1]) + math.abs(spot[2] - wish[2]) + math.abs(spot[3] - wish[3])
		if
			(not best or gap < bestGap)
			and free(spot[1], spot[2], spot[3], 18)
			and (not last or open(last, spot))
		then
			best, bestGap = spot, gap
		end
	end
	if not best then
		print(i, "NO ROOM")
		break
	end
	if last then
		total += math.sqrt((best[1] - last[1]) ^ 2 + (best[2] - last[2]) ^ 2 + (best[3] - last[3]) ^ 2)
	end
	last = best
	print(`		\{ {best[1]}, {best[2]}, {best[3]} },`)
end
print("length", math.floor(total))
