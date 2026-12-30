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
	"Cinematic", -- (id)
	"Cinder", -- (position, seconds until it lands)
	"Picked", -- (node, seconds until it can be gathered again)
	-- client -> server
	"Ready", -- the client listens and has its menu up
	"Enter", -- leave the menu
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
	"Gather",
	"SpendSkill",
	"CallMount",
	"Dismount",
	"SetSetting",
	"TrackQuest",
})
