--!strict
-- Index (collection): completing every papa of a rarity unlocks a one-time reward.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local Papas = require(Shared.Config.Papas)
local Rarity = require(Shared.Rarity)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local StateService = require(script.Parent.StateService)
local Notify = require(script.Parent.Parent.Util.Notify)
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)

local IndexService = {}

-- Reward per rarity order (Common .. Secret).
IndexService.REWARDS =
	table.freeze({ 1_000, 10_000, 150_000, 2_000_000, 40_000_000, 300_000_000, 1_000_000_000 })

local limiter = RateLimiter.new(3, 1)

function IndexService.isComplete(index: { [string]: boolean }, rarityId: string): boolean
	local any = false
	for _, def in Papas.LIST do
		if def.rarity == rarityId then
			any = true
			if not index[def.id] then
				return false
			end
		end
	end
	return any
end

local function claim(player: Player, rarityId: unknown)
	if not limiter:allow(player) or type(rarityId) ~= "string" then
		return
	end
	local data = DataService.get(player)
	local info = Rarity.get(rarityId)
	if not data or info.id ~= rarityId then
		return
	end
	if data.indexRewards[rarityId] then
		Notify.send(player, "You already claimed this reward.", "info")
		return
	end
	if not IndexService.isComplete(data.index, rarityId) then
		Notify.send(player, "You are still missing some " .. info.label .. " Papas.", "bad")
		return
	end
	local reward = IndexService.REWARDS[info.order] or 0
	data.indexRewards[rarityId] = true
	data.coins += reward
	StateService.markDirty(player)
	Notify.send(player, info.label .. " collection complete! +" .. Format.coins(reward), "rare")
end

function IndexService.init(_self: any)
	Remotes.event("ClaimIndexReward").OnServerEvent:Connect(claim)
end

return IndexService
