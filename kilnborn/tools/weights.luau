-- lune run tools/weights : triangles in every packed model, heaviest first
local fs, serde = require("@lune/fs"), require("@lune/serde")
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local VALUE = {}
for i = 1, 64 do
	VALUE[string.byte(ALPHABET, i)] = i - 1
end
local function base64(text)
	local out, size = buffer.create(#text // 4 * 3), 0
	for i = 1, #text, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local n = VALUE[a] * 262144 + VALUE[b] * 4096 + (VALUE[c] or 0) * 64 + (VALUE[d] or 0)
		buffer.writeu8(out, size, n // 65536)
		buffer.writeu8(out, size + 1, n // 256 % 256)
		buffer.writeu8(out, size + 2, n % 256)
		size += if d ~= 61 then 3 elseif c ~= 61 then 2 else 1
	end
	return buffer.readstring(out, 0, size)
end
local list = {}
for _, file in fs.readDir("src/meshes") do
	local name = string.match(file, "^([^.]+)%.luau$")
	if name then
		local packed, i = require("../src/meshes/" .. name), 2
		while fs.isFile(`src/meshes/{name}.{i}.luau`) do
			packed ..= require(`../src/meshes/{name}.{i}`)
			i += 1
		end
		local b = buffer.fromstring(serde.decompress("zstd", base64(packed)))
		local at, total, pieces = 1, 0, {}
		local function text()
			local length = buffer.readu8(b, at)
			at += 1 + length
			return buffer.readstring(b, at - length, length)
		end
		for _ = 1, buffer.readu8(b, 0) do
			local piece = text()
			text()
			text()
			text()
			local flags = buffer.readu8(b, at)
			at += 3 + (if bit32.btest(flags, 4) then 19 else 0) + 24
			local vertices, faces = buffer.readu16(b, at), buffer.readu16(b, at + 2)
			local colors, normals = buffer.readu16(b, at + 4), buffer.readu16(b, at + 6)
			at += 8 + vertices * 10 + (colors + normals) * 3 + faces * 6
			at += if bit32.btest(flags, 8) then 16 + vertices * 4 else 0
			total += faces
			table.insert(pieces, `{piece} {faces}`)
		end
		table.insert(list, { name = name, total = total, pieces = table.concat(pieces, ", ") })
	end
end
table.sort(list, function(a, b)
	return a.total > b.total
end)
for _, each in list do
	print(
		each.total,
		each.name,
		if #each.pieces < 150 then each.pieces else string.sub(each.pieces, 1, 150) .. "..."
	)
end
