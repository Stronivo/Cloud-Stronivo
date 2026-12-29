--!strict
-- The latest profile snapshot, and a way to hear about new ones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage:WaitForChild("Shared").Types)
local Net = require(script.Parent.Net)

local Store = { profile = nil :: Types.Profile? }
local listeners: { (Types.Profile) -> () } = {}

function Store.watch(listener: (Types.Profile) -> ())
	table.insert(listeners, listener)
	if Store.profile then
		listener(Store.profile)
	end
end

function Store.start()
	Net.on("State", function(state)
		-- empty tables arrive as tables, missing ones never do
		Store.profile = state
		for _, listener in listeners do
			listener(state)
		end
	end)
end

return Store
