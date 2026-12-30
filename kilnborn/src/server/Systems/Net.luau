--!strict
-- The only door between clients and the server. Handlers run only after the
-- caller passed a rate limit and every argument passed its check.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)

export type Check = (any) -> boolean
type Bucket = { tokens: number, last: number }

local Net = {}
local events: { [string]: RemoteEvent } = {}
local buckets: { [Player]: { [string]: Bucket } } = {}

function Net.allow(player: Player, key: string, rate: number, burst: number): boolean
	local mine = buckets[player]
	if not mine then
		if player.Parent ~= Players then
			return false
		end
		mine = {}
		buckets[player] = mine
	end
	local now = os.clock()
	local bucket = mine[key]
	if not bucket then
		bucket = { tokens = burst, last = now }
		mine[key] = bucket
	end
	bucket.tokens = math.min(burst, bucket.tokens + (now - bucket.last) * rate)
	bucket.last = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

function Net.boolean(value: any): boolean
	return type(value) == "boolean"
end

-- For an argument whose check depends on another: the handler must check it.
function Net.any(value: any): boolean
	return value ~= nil
end

function Net.number(min: number, max: number): Check
	return function(value)
		return type(value) == "number" and value == value and value >= min and value <= max
	end
end

function Net.integer(min: number, max: number): Check
	return function(value)
		return type(value) == "number" and value == value and value >= min and value <= max and value % 1 == 0
	end
end

function Net.keyOf(options: { [string]: any }): Check
	return function(value)
		return type(value) == "string" and #value <= 40 and options[value] ~= nil
	end
end

function Net.vector(limit: number): Check
	return function(value)
		return typeof(value) == "Vector3" and value == value and value.Magnitude <= limit
	end
end

function Net.instance(class: string): Check
	return function(value)
		return typeof(value) == "Instance" and value:IsA(class)
	end
end

function Net.on(name: string, rate: number, burst: number, checks: { Check }, handler: (Player, ...any) -> ())
	local event = assert(events[name], "unknown remote " .. name)
	event.OnServerEvent:Connect(function(player, ...)
		if not Net.allow(player, name, rate, burst) or select("#", ...) ~= #checks then
			return
		end
		for i, check in checks do
			if not check((select(i, ...))) then
				return
			end
		end
		handler(player, ...)
	end)
end

function Net.fire(player: Player, name: string, ...: any)
	events[name]:FireClient(player, ...)
end

function Net.fireAll(name: string, ...: any)
	events[name]:FireAllClients(...)
end

function Net.init()
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in Remotes do
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = folder
		events[name] = event
	end
	folder.Parent = ReplicatedStorage
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

return Net
