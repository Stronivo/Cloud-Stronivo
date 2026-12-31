--!strict
-- Pure rules for saved profiles: defaults, repair, migration and the session
-- lock. No Roblox services here, so all of it runs in tests.
local Items = require("../Items")
local Looks = require("../Looks")
local Types = require("../Types")

local ProfileData = { VERSION = 1 }

export type Lock = { job: string, time: number }
export type Record = { data: any, lock: Lock? }

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = copy(v)
	end
	return out
end
ProfileData.copy = copy

function ProfileData.new(): Types.Profile
	return {
		version = ProfileData.VERSION,
		created = false,
		look = copy(Looks.default),
		level = 1,
		xp = 0,
		skillPoints = 0,
		skills = {},
		shards = 0,
		inventory = { rib_knife = 1, reed_bow = 1, arrow = 12 },
		equipped = { weapon = "rib_knife", bow = "reed_bow", charm = "" },
		quests = {},
		done = {},
		choices = {},
		tracked = "",
		reputation = {},
		mounts = {},
		bonding = {},
		bestiary = {},
		lore = {},
		records = {},
		regions = {},
		settings = { music = 0.6, sfx = 0.8, shake = true, detail = "auto" },
		dailyDay = 0,
	}
end

function ProfileData.validLook(look: any): boolean
	if type(look) ~= "table" then
		return false
	end
	for _, slot in { "glaze", "seam", "mask", "crest", "shawl" } do
		if type(look[slot]) ~= "string" or (Looks :: any)[slot][look[slot]] == nil then
			return false
		end
	end
	return true
end

-- MIGRATIONS[n] turns a version n profile into version n + 1.
local MIGRATIONS: { [number]: (any) -> any } = {}

-- Returns a playable profile, or nil when the data must not be touched.
function ProfileData.repair(data: any): Types.Profile?
	if type(data) ~= "table" or type(data.version) ~= "number" or data.version > ProfileData.VERSION then
		return nil
	end
	data = copy(data)
	while data.version < ProfileData.VERSION do
		local step = MIGRATIONS[data.version]
		if not step then
			return nil
		end
		data = step(data)
		data.version += 1
	end
	for key, default in ProfileData.new() :: any do
		if type(data[key]) ~= type(default) then
			data[key] = copy(default)
		end
	end
	-- settings added later take their default
	for key, default in ProfileData.new().settings :: any do
		if type(data.settings[key]) ~= type(default) then
			data.settings[key] = default
		end
	end
	if not ProfileData.validLook(data.look) then
		data.look = copy(Looks.default)
	end
	for id, count in data.inventory do
		if not Items[id] or type(count) ~= "number" or count < 1 then
			data.inventory[id] = nil
		end
	end
	for slot, default in { weapon = "rib_knife", bow = "reed_bow", charm = "" } do
		local id = data.equipped[slot]
		if type(id) ~= "string" or (id ~= "" and not data.inventory[id]) then
			data.equipped[slot] = default
		end
	end
	return data
end

-- Decides whether this server may own the record.
-- Reasons: "ok" | "locked" | "unreadable"
function ProfileData.claim(stored: any, job: string, now: number, stale: number): (Record?, string)
	if stored == nil then
		return { data = ProfileData.new(), lock = { job = job, time = now } }, "ok"
	end
	if type(stored) ~= "table" then
		return nil, "unreadable"
	end
	local lock = stored.lock
	if type(lock) == "table" and lock.job ~= job and now - (tonumber(lock.time) or 0) < stale then
		return nil, "locked"
	end
	local data = ProfileData.repair(stored.data)
	if not data then
		return nil, "unreadable"
	end
	return { data = data, lock = { job = job, time = now } }, "ok"
end

-- Returns the record to write, or nil when another server took the lock.
function ProfileData.commit(stored: any, profile: any, job: string, now: number, release: boolean): Record?
	if type(stored) ~= "table" or type(stored.lock) ~= "table" or stored.lock.job ~= job then
		return nil
	end
	return { data = profile, lock = if release then nil else { job = job, time = now } }
end

return ProfileData
