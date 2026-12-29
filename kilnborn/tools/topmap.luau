-- Samples the height field for a quick picture of the layout, without Studio.
-- Run: lune run tools/topmap out.csv  (512 x 512 rows: height, shade, material)
local fs = require("@lune/fs")
local process = require("@lune/process")
local W = require("../src/shared/WorldDef")
local N = 512
local out = table.create(N * N)
local step = 2048 / N
for j = 0, N - 1 do
	for i = 0, N - 1 do
		local x, z = -1024 + (i + 0.5) * step, -1024 + (j + 0.5) * step
		local h = W.heightAt(x, z)
		local hx, hz = W.heightAt(x + 4, z), W.heightAt(x, z + 4)
		local s = math.sqrt((hx - h) ^ 2 + (hz - h) ^ 2) / 4
		out[#out + 1] = string.format("%.1f,%.2f,%s", h, ((h - hx) + (h - hz)) / 8, W.materialAt(x, z, h, s))
	end
end
fs.writeFile(process.args[1], table.concat(out, "\n"))
