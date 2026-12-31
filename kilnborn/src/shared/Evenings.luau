--!strict
-- Talk by the fire at the Cooling Bed. Each evening is heard once, after the
-- quest it follows. Nobody asks for anything here.
export type Line = { who: string, text: string }
export type Evening = { id: string, after: string, lines: { Line }, quiet: string }
local function say(who: string, text: string): Line
	return { who = who, text = text }
end
return {
	{
		id = "first",
		after = "n_small",
		lines = {
			say("Pell", "It sat there the whole time you were gone. Looking at the door."),
			say("Nib", "There is a door?"),
			say("Pell", "There is a curtain. You can call it a door."),
			say("Nib", "I have a door."),
		},
		quiet = "Nib has fallen asleep sitting up. Don't move. It took a while.",
	},
	{
		id = "hill",
		after = "c2_geese",
		lines = {
			say("Nib", "You smell of smoke. Not this smoke."),
			say("Pell", "That is Clinker Rest. They burn everything there twice."),
			say("Nib", "Do they sing if nobody listens?"),
			say("Pell", "Every night for eleven years."),
		},
		quiet = "On a still night you can almost hear them from here. Almost.",
	},
	{
		id = "ram",
		after = "c2_ram",
		lines = {
			say("Nib", "The ram looked at me."),
			say("Pell", "And?"),
			say("Nib", "I looked at it more."),
			say("Pell", "That is how you win with rams. And with most people."),
		},
		quiet = "Nib is practising looking. You are doing well not to laugh.",
	},
	{
		id = "salt",
		after = "c3_council",
		lines = {
			say("Pell", "Hullhaven. I went once. Brack weighed my hat."),
			say("Nib", "Did it weigh enough?"),
			say("Pell", "Nothing ever weighs enough in Hullhaven."),
			say("Nib", "My hat is a lid."),
			say("Pell", "Your hat is priceless. Do not let Brack near it."),
		},
		quiet = "I should write to that old crab. I won't. But I should.",
	},
	{
		id = "bell",
		after = "c3_bell",
		lines = {
			say("Pell", "I was filling the kettle when it rang. I filled the floor instead."),
			say("Nib", "It went in here."),
			say("Pell", "In your chest? That is where they are supposed to go."),
			say("Nib", "It is still going."),
		},
		quiet = "The last time I heard that bell, I was not sitting here alone either.",
	},
	{
		id = "council",
		after = "c3_side",
		lines = {
			say("Nib", "What did they ask you?"),
			say("Pell", "They asked whose fire it is."),
			say("Nib", "It is the fire's fire."),
			say("Pell", "Eleven years of meetings, and nobody said that."),
		},
		quiet = "You carried an answer all that way. You may put it down here for a bit.",
	},
	{
		id = "toll",
		after = "c4_matron",
		lines = {
			say("Pell", "Show me the arm. No, the other one. The one you are hiding."),
			say("Nib", "Is it broken?"),
			say("Pell", "It is about to be the best part of the arm. Hold the light."),
			say("Nib", "I am holding it with both."),
		},
		quiet = "There. Gold sets slowly. So do people.",
	},
	{
		id = "cold",
		after = "c4_mouth",
		lines = {
			say("Nib", "The ones on the hill. They look like me."),
			say("Pell", "They do."),
			say("Nib", "Did nobody walk them to a fire?"),
			say("Pell", "Not yet."),
		},
		quiet = "It has not asked again. It put its shawl by the door, though. For someone.",
	},
	{
		id = "door",
		after = "c5_door",
		lines = {
			say("Pell", "I knew a potter once who worked with the left hand. Always late. Always sorry."),
			say("Nib", "Did you wait?"),
			say("Pell", "I dusted a bed for eleven years, Nib."),
			say("Nib", "That is waiting."),
			say("Pell", "Yes. I suppose that is what it was."),
		},
		quiet = "Stay as long as you like. That is what the third log is for.",
	},
} :: { Evening }
