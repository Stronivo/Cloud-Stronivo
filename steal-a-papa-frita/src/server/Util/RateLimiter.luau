--!strict
-- Per-player token bucket. Use one limiter per remote:
--   local limiter = RateLimiter.new(5, 1) -- burst 5, refill 1/s
--   if not limiter:allow(player) then return end

local Players = game:GetService("Players")

export type RateLimiter = {
	allow: (self: RateLimiter, player: Player) -> boolean,
}

type Bucket = { tokens: number, last: number }

local RateLimiter = {}

local all: { { [Player]: Bucket } } = {}

function RateLimiter.new(burst: number, perSecond: number): RateLimiter
	local buckets: { [Player]: Bucket } = {}
	table.insert(all, buckets)

	local limiter = {} :: RateLimiter

	function limiter.allow(_self: RateLimiter, player: Player): boolean
		local now = os.clock()
		local bucket = buckets[player]
		if not bucket then
			bucket = { tokens = burst, last = now }
			buckets[player] = bucket
		end
		bucket.tokens = math.min(burst, bucket.tokens + (now - bucket.last) * perSecond)
		bucket.last = now
		if bucket.tokens >= 1 then
			bucket.tokens -= 1
			return true
		end
		return false
	end

	return limiter
end

Players.PlayerRemoving:Connect(function(player)
	for _, buckets in all do
		buckets[player] = nil
	end
end)

return RateLimiter
