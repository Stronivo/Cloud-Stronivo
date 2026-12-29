--!strict
-- The full client/server API. One line per remote.
return table.freeze({
	-- server -> client
	"State", -- full profile snapshot
	"Notify", -- (text, kind)
	"Dialogue", -- (payload | nil)
	"Shot", -- (from, to)
	"Telegraph", -- (position, radius, seconds)
	"Hit", -- (position, amount, crit, targetWasPlayer)
	"Mounted", -- (kind | nil, model)
	"Cinematic", -- (id)
	"Weather", -- (regionId, weather)
	-- client -> server
	"Ready",
	"SetLook",
	"Sprint",
	"Attack",
	"Shoot",
	"Dodge",
	"Block",
	"DialogueChoice",
	"Craft",
	"Buy",
	"Sell",
	"Equip",
	"UseItem",
	"DropItem",
	"SpendSkill",
	"CallMount",
	"Dismount",
	"SetSetting",
	"TrackQuest",
})
