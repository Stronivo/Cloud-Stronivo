--!strict
export type Look = {
	glaze: string,
	seam: string,
	mask: string,
	crest: string,
	shawl: string,
}
export type QuestState = { step: number, count: number }
export type Profile = {
	version: number,
	created: boolean,
	look: Look,
	level: number,
	xp: number,
	skillPoints: number,
	skills: { [string]: number },
	shards: number,
	inventory: { [string]: number },
	equipped: { weapon: string, bow: string, charm: string },
	quests: { [string]: QuestState },
	done: { [string]: boolean },
	choices: { [string]: string },
	tracked: string,
	reputation: { [string]: number },
	mounts: { [string]: number }, -- kind -> bond xp
	bonding: { [string]: number }, -- treats given so far
	bestiary: { [string]: number }, -- how many were beaten
	lore: { [string]: { [string]: boolean } }, -- what each animal was seen doing
	records: { [string]: number }, -- best times on the courses
	regions: { [string]: boolean },
	settings: { music: number, sfx: number, shake: boolean, detail: string }, -- detail: auto | full | light
	dailyDay: number,
}
export type Item = {
	name: string,
	kind: string, -- weapon | bow | charm | resource | consumable | creature | quest
	rarity: number,
	desc: string,
	price: number?,
	damage: number?,
	cooldown: number?,
	reach: number?,
	heal: number?,
	stamina: number?,
	armor: number?,
	heatWard: number?,
}
export type Step = {
	kind: string, -- talk | kill | collect | visit | bond | craft | race | listen | escort
	target: string,
	amount: number,
	text: string,
}
export type Quest = {
	title: string,
	category: string,
	chapter: number?,
	giver: string,
	desc: string,
	requires: { string },
	steps: { Step },
	xp: number,
	shards: number,
	gives: { [string]: number }?, -- handed over when the quest starts
	items: { [string]: number }?, -- reward
	rep: { [string]: number }?,
}
return nil
