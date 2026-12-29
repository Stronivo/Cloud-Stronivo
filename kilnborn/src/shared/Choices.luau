--!strict
-- Decisions attached to a quest's final talk step.
export type Choice = {
	id: string,
	label: string,
	reply: { string },
	rep: { [string]: number },
	needs: { [string]: number }?,
}
return {
	c3_side = {
		{
			id = "feed",
			label = "Feed the fire. It is all we came from.",
			reply = {
				"Cinnabar will weep. Quietly, where nobody can see.",
				"I hope you are right about this.",
			},
			rep = { choir = 20, loom = -10 },
		},
		{
			id = "rest",
			label = "Let it rest. We can learn another way.",
			reply = { "Thank you. I was afraid I was only tired." },
			rep = { loom = 20, choir = -10 },
		},
		{
			id = "ask",
			label = "Nobody decides until we look inside.",
			reply = { "Brack laughed out loud when I told him. Then he offered a boat." },
			rep = { tide = 20, loom = 5, choir = 5 },
		},
	},
	c5_door = {
		{
			id = "open",
			label = "Open the door. Let them out as they are.",
			reply = {
				"They come out by the hundred, soft-edged and blinking. Nobody is finished. Nobody seems to mind.",
				"The Kiln goes dark behind them, and for the first time it looks like a room.",
			},
			rep = { loom = 30, choir = -5 },
		},
		{
			id = "fire",
			label = "Relight it. Give them what we were given.",
			reply = {
				"The Choir sings for three days. Every seam in every settlement dims a little, and the fire takes it.",
				"On the fourth morning, they walk out ringing like bells.",
			},
			rep = { choir = 30, loom = -5 },
		},
		{
			id = "share",
			label = "Carry the fire home. A small kiln in every town.",
			reply = {
				"You pass the coals down the mountain hand to hand: Choir, Loom, Tide.",
				"By winter there is a kiln in every square, and nobody is ever late again.",
			},
			rep = { loom = 20, choir = 20, tide = 20 },
			needs = { loom = 20, choir = 20, tide = 20 },
		},
	},
} :: { [string]: { Choice } }
