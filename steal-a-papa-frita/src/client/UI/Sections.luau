--!strict
-- The game's main sections: one colour and one icon each, shared by the side menu
-- and the window headers so they always match.

local Theme = require(script.Parent.Theme)

export type Section = { id: string, label: string, title: string, color: Color3, icon: string }

local LIST: { Section } = {
	{ id = "Shop", label = "SHOP", title = "TREADMILL SHOP", color = Theme.Orange, icon = "🛒" },
	{ id = "Index", label = "COLLECTION", title = "COLLECTION", color = Theme.Blue, icon = "📖" },
	{
		id = "Upgrades",
		label = "UPGRADES",
		title = "BASE UPGRADES",
		color = Theme.Green,
		icon = "🔧",
	},
	{ id = "Worlds", label = "ZONES", title = "ZONES", color = Theme.Purple, icon = "🗺️" },
	{ id = "Rebirth", label = "REBIRTH", title = "REBIRTH", color = Theme.Ketchup, icon = "🔄" },
	{ id = "Daily", label = "DAILY", title = "DAILY REWARDS", color = Theme.Gold, icon = "🎁" },
}

local BY_ID: { [string]: Section } = {}
for _, section in LIST do
	BY_ID[section.id] = section
end

local Sections = {}
Sections.LIST = LIST

function Sections.get(id: string): Section
	return BY_ID[id]
end

return Sections
