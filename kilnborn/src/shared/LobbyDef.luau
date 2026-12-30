--!strict
-- The Waiting Yard: a paved island far away from everything else, with four
-- squares in front of four arches. Only numbers, like WorldDef.
local Config = require("./Config")

local LobbyDef = {
	Centre = { 6000, 400, 6000 },
	Paving = 58, -- radius of the paved part
	Floor = 401, -- height people stand on
	Isles = {
		{ x = 6000, z = 6000, y = 397, r = 88, depth = 96, flat = 64 },
		{ x = 6168, z = 5846, y = 372, r = 40, depth = 58 },
		{ x = 5806, z = 5838, y = 430, r = 46, depth = 64 },
		{ x = 5990, z = 5716, y = 452, r = 34, depth = 48 },
		{ x = 6262, z = 5992, y = 446, r = 28, depth = 40 },
		{ x = 5752, z = 6034, y = 384, r = 26, depth = 38 },
	},
}

export type Square = { x: number, z: number, turn: number }
LobbyDef.Squares = {} :: { Square }

-- A gentle arc, so that all four are in view from where people arrive.
for i = 1, Config.Lobby.Squares do
	local a = math.rad((i - (Config.Lobby.Squares + 1) / 2) * 36)
	table.insert(LobbyDef.Squares, {
		x = LobbyDef.Centre[1] + math.sin(a) * 38,
		z = LobbyDef.Centre[3] - math.cos(a) * 38,
		turn = -a, -- radians around Y; the arch is on the -Z side
	})
end

-- Where the newcomer number `i` stands, looking at the squares.
function LobbyDef.arrival(i: number): (number, number, number)
	local a = (i * 0.618) % 1 * math.pi * 2
	return LobbyDef.Centre[1] + math.cos(a) * 8,
		LobbyDef.Floor + 3.5,
		LobbyDef.Centre[3] + 30 + math.sin(a) * 6
end

-- Is this point inside the square, seen from above?
function LobbyDef.inside(square: Square, x: number, z: number): boolean
	local dx, dz = x - square.x, z - square.z
	local c, s = math.cos(square.turn), math.sin(square.turn)
	local half = Config.Lobby.Side / 2
	return math.abs(dx * c - dz * s) <= half and math.abs(dx * s + dz * c) <= half
end

return LobbyDef
