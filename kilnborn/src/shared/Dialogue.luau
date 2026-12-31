--!strict
-- NPC roster and conversations. Quest offers and turn-ins are added by the
-- server from Quests.luau; this file holds voice, choices and shop lists.
export type Npc = {
	name: string,
	title: string,
	faction: string?,
	site: string,
	offset: { number },
	glaze: { number },
	shawl: { number },
	idle: { string },
	night: string?,
	offers: { [string]: { string } },
	ends: { [string]: { string } },
	shop: { string }?,
	after: string?, -- only there once this quest is done
	greet: string?, -- what the prompt says instead of "Talk"
}
return {
	pell = {
		name = "Pell",
		title = "Keeper of the Cooling Bed",
		site = "coolingbed",
		offset = { 8, -6 },
		glaze = { 98, 142, 190 },
		shawl = { 120, 132, 96 },
		idle = {
			"Eleven years I have dusted this bed. You were very late.",
			"If a crack aches before rain, that only means it healed properly.",
		},
		night = "Sit by the pit. New glaze hates the cold.",
		offers = {
			c1_wake = {
				"Don't sit up fast. You will hear a ping. That is just you, cooling.",
				"Nothing has come out of the Kiln since before I had grey glaze. And then, last night: you.",
				"Pick some reeds and get your hands used to being hands. Then follow the lanterns to Hearthloom.",
			},
			n_small = {
				"Hush. Hear that? South of here, in the wood. Something is crying in a snailhouse.",
				"Snailhouses don't cry. I have lived next to them for eleven years. They snore.",
				"Four of them sleep out there. Put your ear to the wall. And take the old fires home, it is going to rain.",
			},
			s_marks = {
				"Look at your heel. There is a stamp. A maker's mark.",
				"I have seen the same mark on loose tiles. Somebody signed the world and then hid the signatures.",
			},
		},
		ends = {
			n_small = {
				"Oh. Oh, look at you. Come in, come in, mind the step.",
				"It has no stamp. So nobody has finished it. Good. Neither am I.",
				"It can have your bed. You were never going to sleep in it anyway.",
			},
			s_marks = {
				"Five tiles. Same hand, same slip of the thumb on every one.",
				"Whoever made us was left-handed, and in a hurry.",
			},
		},
	},
	nib = {
		name = "Nib",
		title = "Not finished yet",
		site = "coolingbed",
		offset = { 23, -13 },
		glaze = { 232, 226, 212 },
		shawl = { 170, 74, 44 },
		after = "n_small",
		greet = "Sit down on the ground",
		idle = {
			"You came back. You keep doing that.",
			"I counted the lanterns. There are more than I have numbers.",
			"Pell says I am drying nicely.",
			"Is rain angry, or is it only wet?",
			"I made a pot. It is a flat pot.",
		},
		night = "The dark is just the lid.",
		offers = {},
		ends = {},
	},
	teasel = {
		name = "Teasel",
		title = "Speaker of the Reed Loom",
		faction = "loom",
		site = "hearthloom",
		offset = { 0, 22 },
		glaze = { 70, 116, 178 },
		shawl = { 214, 150, 62 },
		idle = {
			"A basket is mostly gaps. That is what makes it strong.",
			"We were all fired once. Nobody asks whether we wanted to be.",
		},
		night = "The lanterns are lit for whoever is still walking.",
		offers = {
			c1_burrs = {
				"So you are the late one. Pell said you would be taller. Welcome to Hearthloom.",
				"Burrhogs have taken the south path. Three fewer would be a courtesy.",
				"And use the potter's wheel by my door. Anyone who shoots should know how an arrow is made.",
			},
			c1_letter = {
				"Leaves here are letters that never reached anyone. We don't read them. Usually.",
				"One fell the night you were fired. I read the front. It has your name.",
			},
			c2_march = {
				"'Ask the Choir why it is so quiet in there.' No signature.",
				"The Soot Choir sings to the Kiln from Clinker Rest. Wear this shawl. The march is not kind to new glaze.",
			},
			c3_side = {
				"They argued until the lamps went out. Cinnabar would feed the fire. I would let it rest. Brack would like a price.",
				"You were in there last. So. What do we tell them?",
			},
			d_gather = { "Baskets don't fill themselves. Eight reeds, if your hands are free." },
		},
		ends = {
			c1_burrs = { "Quiet again. Good hands, no wasted steps." },
			c1_letter = { "It is one line long.", "'Ask the Choir why it is so quiet in there.'" },
			d_gather = { "Good reeds. Same again tomorrow." },
			c3_side = { "Then that is what I will carry back." },
		},
		shop = { "arrow", "clay_patch", "reed", "raw_clay", "clinker", "honey_wick", "fork_spear" },
	},
	osier = {
		name = "Osier",
		title = "Kite-hand of Highline",
		faction = "loom",
		site = "highline",
		offset = { 6, 10 },
		glaze = { 122, 160, 200 },
		shawl = { 104, 58, 82 },
		idle = {
			"Look up. No, further up. That one was my favourite.",
			"Vellwings like honey wick and people who stand still.",
		},
		offers = {
			s_silk = {
				"I flew them for years. Then the wind changed and the lines went slack and the kites kept flying.",
				"Bring down three. Bring me the silk. I owe them a proper burial, or a better frame.",
			},
			s_line = {
				"See the rings? Kite cane. I hung them when my knees still agreed with me.",
				"Start at the post by my fire. The clock is honest. The wind is not.",
			},
		},
		ends = {
			s_line = {
				"I watched the whole way with one eye shut.",
				"Here, a ribbon. Now everyone can see where you have been.",
			},
			s_silk = { "This one had a patch I sewed. Thank you. Take the bow, I am done with strings." },
		},
		shop = { "honey_wick", "arrow", "salt_tea" },
	},
	cinnabar = {
		name = "Mother Cinnabar",
		title = "First Voice of the Soot Choir",
		faction = "choir",
		site = "clinkerrest",
		offset = { 0, 26 },
		glaze = { 48, 70, 128 },
		shawl = { 47, 40, 45 },
		idle = {
			"We sing so the fire knows someone is home.",
			"My seams are half gold and half stubbornness.",
		},
		night = "Hear that? Neither do I. That is the trouble.",
		offers = {
			c2_geese = {
				"The Loom sends me a child with wet glaze. Fine. You can carry a tune or carry a blade.",
				"Flintgeese are nesting on the singing hill. Clear them, bring clinker for the stove, and I will tell you what we hear.",
			},
			c3_council = {
				"We hear nothing. Eleven years of nothing. So I would give it our gold. Every seam we have, back into the fire.",
				"Teasel calls that cruelty. Go and ask the salt people what they call it.",
			},
			c4_mouth = {
				"They came down the road at dawn. People-shaped. Not finished.",
				"Go to the Mouth. Be gentle if they let you. Listen if they don't.",
			},
			c5_door = {
				"'Let us out.' That is what they said? Then the fire is not dying. It is crowded.",
				"Take this key. My grandmother told me it fits a door and made me promise never to ask which.",
				"Climb to the Firing Floor. Something up there is leaning on that door.",
			},
		},
		ends = {
			c2_march = { "You walked here in new glaze? Brave, or badly advised." },
			c2_geese = { "There. You can hear the hill again." },
			c4_mouth = { "'Let us out.' Say it again. Slowly." },
		},
		shop = { "ash_shawl", "clinker", "clay_patch", "slag_maul", "mineral_lick" },
	},
	ferrous = {
		name = "Ferrous",
		title = "Ramkeeper",
		faction = "choir",
		site = "clinkerrest",
		offset = { -46, -12 },
		glaze = { 58, 92, 150 },
		shawl = { 170, 74, 44 },
		idle = {
			"A ram knows if you are lying. So do I, but the ram does something about it.",
			"Don't lean on the fence. Some of it is crabs.",
		},
		offers = {
			c2_ram = {
				"Nobody walks to the Kiln. Here, three licks. Find a wild one, move slow, keep your fingers flat.",
			},
			c4_matron = {
				"East road is shut. The Matron is sitting on it, and she is bigger than she was.",
				"Hit the glow, not the shell. When she lifts, move.",
			},
			s_crabs = {
				"Three fence posts got up and left. Crack four of them so the rest remember what a fence is.",
			},
		},
		ends = {
			c2_ram = { "He likes you. He has poor taste, but he likes you." },
			c4_matron = { "I felt it from here. Every tile on every ram rattled." },
			s_crabs = { "Quiet fence. Lovely." },
		},
	},
	brack = {
		name = "Captain Brack",
		title = "Tallykeeper of the Tidewrights",
		faction = "tide",
		site = "hullhaven",
		offset = { 0, 20 },
		glaze = { 84, 140, 176 },
		shawl = { 232, 220, 200 },
		idle = {
			"Everything here used to float. Now it lives indoors.",
			"Salt keeps. That is the whole philosophy.",
		},
		night = "At night the mirror shows you the sky with one extra star. We don't discuss it.",
		offers = {
			c3_bell = {
				"Burn it, bury it. Has either of them asked what we are owed? No.",
				"Ring the Bell Stack and they will have to sit at one table. The tongue sank with the old kiln. Bring a deep breath.",
				"Then you will need wings. Here. Vellwings can be bribed.",
			},
			s_heron = { "Four herons. I have a list of grievances and it is laminated in salt." },
			d_salt = { "Mirror needs scraping. Eight crusts, fair weight." },
		},
		ends = {
			c3_council = { "So the last one out of the oven comes to see the sea. Sit." },
			c3_bell = { "I heard it from the jetty. I had forgotten it was in tune." },
			s_heron = { "Paid in full. I have crossed out one line." },
			d_salt = { "Good weight." },
		},
		shop = { "salt_tea", "brine_shrimp", "salt_crust", "rib_bow", "salt_glaze", "gold_mend" },
	},
	door = {
		name = "The Door",
		title = "It is warm. Something is breathing behind it",
		site = "firingfloor",
		offset = { 0, -58 },
		glaze = { 42, 58, 104 },
		shawl = { 240, 190, 82 },
		idle = { "The iron is warm under your palm." },
		offers = {},
		ends = {},
	},
} :: { [string]: Npc }
