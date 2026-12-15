--!strict
-- Random server events. One runs every MIN..MAX seconds, announced ANNOUNCE seconds ahead.

export type EventId = "Viernes" | "Invasion" | "GoldenRain" | "SpeedRush" | "SecretFry"

export type EventDef = {
	id: EventId,
	title: string,
	description: string,
	duration: number,
	weight: number,
	color: Color3,
}

local LIST: { EventDef } = {
	{
		id = "Viernes",
		title = "¡VIERNES DE PAPAS FRITAS!",
		description = "¡Monedas x2 y lluvia de papas!",
		duration = 180,
		weight = 3,
		color = Color3.fromRGB(255, 194, 26),
	},
	{
		id = "Invasion",
		title = "¡PAPOI INVASION!",
		description = "¡Papas salvajes en el centro! Atrápalas.",
		duration = 90,
		weight = 3,
		color = Color3.fromRGB(255, 138, 31),
	},
	{
		id = "GoldenRain",
		title = "¡LLUVIA DORADA!",
		description = "Papas doradas en las cintas (x2 $/s).",
		duration = 120,
		weight = 3,
		color = Color3.fromRGB(255, 215, 60),
	},
	{
		id = "SpeedRush",
		title = "¡SPEED RUSH!",
		description = "Velocidad x2 en cintas y pista.",
		duration = 120,
		weight = 3,
		color = Color3.fromRGB(47, 164, 255),
	},
	{
		id = "SecretFry",
		title = "¡SECRET FRY!",
		description = "El Rey de las Papas apareció en un lugar secreto…",
		duration = 90,
		weight = 1,
		color = Color3.fromRGB(226, 50, 31),
	},
}

local BY_ID: { [string]: EventDef } = {}
for _, def in LIST do
	BY_ID[def.id] = def
	table.freeze(def)
end

local Events = {}

Events.LIST = table.freeze(LIST)
Events.MIN_INTERVAL = 8 * 60
Events.MAX_INTERVAL = 12 * 60
Events.ANNOUNCE_SECONDS = 30
Events.VIERNES_COIN_MULTIPLIER = 2
Events.REAL_FRIDAY_COIN_MULTIPLIER = 3
Events.GOLDEN_CHANCE = 0.25
Events.SPEED_RUSH_MULTIPLIER = 2
Events.INVASION_COUNT = 20

function Events.get(id: string): EventDef?
	return BY_ID[id]
end

return table.freeze(Events)
