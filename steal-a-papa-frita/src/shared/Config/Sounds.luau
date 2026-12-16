--!strict
-- All audio is free Creator Store audio (APM Music, DistroKid, Pro Sound Effects, verified
-- licensed uploads). SoundController skips ids of 0.

local Sounds = {
	-- Music per zone (Creator Store, free; licensed for use in Roblox experiences).
	Music = {
		Hub = 1835450413, -- APM "Little Toys" (home: bases and plaza)
		Farm = 9039543928, -- APM "Snappy Clappy (c)": playful pizzicato for Fry Valley
		City = 133054760890124, -- DistroKid "Funk Song Groove City Nights"
		Desert = 1840347412, -- APM "Way Out West"
		Candy = 1835450617, -- APM "Xylocomic"
		Frozen = 127541805467143, -- DistroKid "Brittle Winter Air"
		Mushroom = 70408659768446, -- DistroKid "Whispering Winds"
		Jungle = 1844572974, -- APM "Zikhulindele"
		Volcano = 1843011412, -- APM "War Drums Of The North (Loop)"
		Viernes = 1845447897, -- APM "Showtime" (Viernes event)
	},
	-- Quiet ambience under the music (Pro Sound Effects via Creator Store, free).
	Ambient = {
		Home = 9112835306, -- "Neighborhood Birds 1"
		Farm = 9112835306,
		City = 9112819963, -- "Las Vegas Night Traffic 1"
		Mushroom = 9112800287, -- "Jungle Ambience 2" (night insects)
		Jungle = 9112803829, -- "Jungle Birds 2"
		Volcano = 9112823197, -- "Lava Rumble 1"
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
