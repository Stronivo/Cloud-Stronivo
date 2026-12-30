--!strict
-- The rules of one waiting square, without any Roblox types. The clock starts
-- with the first person in; a full square, or the end of the clock, sends
-- everyone who is standing there. Whoever steps out loses their place.
local Config = require("../Config")

export type Square = { members: { any }, ends: number?, full: boolean }

local Waiting = {}
local L = Config.Lobby

function Waiting.new(): Square
	return { members = {}, ends = nil, full = false }
end

-- `inside` is everyone standing in the square now. Returns who leaves, if it is
-- time, and empties the square for the next group.
function Waiting.step(square: Square, inside: { any }, now: number): { any }?
	local kept = {}
	for _, member in square.members do
		if table.find(inside, member) then
			table.insert(kept, member)
		end
	end
	-- places go in the order people came
	for _, someone in inside do
		if #kept < L.Seats and not table.find(kept, someone) then
			table.insert(kept, someone)
		end
	end
	square.members = kept
	if #kept == 0 then
		square.ends, square.full = nil, false
		return nil
	end
	local full = #kept >= L.Seats
	if not square.ends then
		square.ends = now + L.Wait
	end
	if full and not square.full then
		square.ends = math.min(square.ends :: number, now + L.FullWait)
	elseif square.full and not full then
		-- someone changed their mind at the last moment: a fresh wait for a fourth
		square.ends = now + L.Wait
	end
	square.full = full
	if now < square.ends :: number then
		return nil
	end
	square.members, square.ends, square.full = {}, nil, false
	return kept
end

return Waiting
