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
	"Say", -- ({ who, text, seconds } | nil) spoken nearby, shown as a subtitle
	"Race", -- ({ next, began, best } | { time, medal } | nil)
	"Travel", -- ({ names } | nil) off to the island, or not after all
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
	"Watch", -- (root of the animal in view)
	"CallMount",
	"StandUp", -- from the fire
	"Dismount",
	"SetSetting",
	"TrackQuest",
})
