--!strict
-- Sound effects are free Creator Store audio. Music is still PLACEHOLDER (0 = silent):
-- add licensed tracks before release. SoundController skips ids of 0.

local Sounds = {
	Music = {
		Hub = 0, -- PLACEHOLDER
		Desert = 0, -- PLACEHOLDER
		Frozen = 0, -- PLACEHOLDER
		Volcano = 0, -- PLACEHOLDER
		Space = 0, -- PLACEHOLDER
		Viernes = 0, -- PLACEHOLDER
	},
	Sfx = {
		Buy = 134810204798705, -- Creator Store (free): "Cash Register"
		Collect = 1169806635, -- Creator Store (free): "Coin Collect 2 - SFX"
		StealStart = 99963459517796, -- Creator Store (free): "Magic Summon SFX"
		StealAlarm = 7939429566, -- Creator Store (free): "Classic Siren alarm"
		Lock = 125668431395078, -- Creator Store (free): "Fuse Complete Chime"
		Rebirth = 76947328391909, -- Creator Store (free): "Egg Burst Epic"
		Orb = 109359226723492, -- Creator Store (free): "cartoon bubble pop"
		Portal = 99963459517796, -- Creator Store (free): "Magic Summon SFX"
		SecretSpawn = 125668431395078, -- Creator Store (free): "Fuse Complete Chime"
		Papoi = 109359226723492, -- Creator Store (free): "cartoon bubble pop"
		Click = 15051647685, -- Creator Store (free): "UI_BUTTON_CLICK"
		Error = 0, -- PLACEHOLDER
	},
}

return table.freeze(Sounds)
