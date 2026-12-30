--!strict
-- What Pell writes in the field book. The first line of each animal is its note
-- in Creatures; these two are earned by watching it.
export type Page = { known: string, understood: string }
return {
	vellwing = {
		known = "The dust on its wings is warm. It rests facing the wind and leaves one antenna up.",
		understood = "It does not carry you. It agrees to go the same way for a while.",
	},
	goldwing = {
		known = "It circles the Bell Stack three times before it lands, always the same way round.",
		understood = "I think it is listening for the bell. I think it has been listening for eleven years.",
	},
	kilnram = {
		known = "The tiles overlap downhill, so rain runs off. It still stands under trees and sulks.",
		understood = "They walk down off the terraces before the Kiln wakes. Follow the rams, not the sky.",
	},
	brinewick = {
		known = "Swims in slow figures of eight, lamp low. The young keep to the inside of the loop.",
		understood = "It turned its lamp down when I dimmed mine. That is manners.",
	},
	snailhouse = {
		known = "There is a chimney. On cold mornings there is smoke.",
		understood = "I knocked. Something put the kettle on.",
	},
	burrhog = {
		known = "It picks a line before it moves and cannot change its mind. Step sideways.",
		understood = "They roll at feet, not at people. Take your boots off and see.",
	},
	clinkercrab = {
		known = "Count the rocks when you arrive. Count them again before you sit down.",
		understood = "It pries warm stones out of the march and sleeps on top of them. I would too.",
	},
	flintgoose = {
		known = "Always three. The loud one is never the one that bites.",
		understood = "They pair for life and then argue about it. The third one is a referee.",
	},
	glassheron = {
		known = "It strikes at whatever moves first, so it loses to its own reflection most mornings.",
		understood = "Hollow bones, hollow beak. When the wind is right, the whole flock hums.",
	},
	ribboneel = {
		known = "Hangs its lamp above the weed and waits below. Look under the light.",
		understood = "It copies the brinewick's lamp. Badly. The young ones have learned to tell.",
	},
	stringless = {
		known = "It always dives from the side the sun is on.",
		understood = "Every one still trails a hand's width of string. They never bite through it.",
	},
	unfired = {
		known = "They walk toward warmth, whoever is holding it.",
		understood = "They are not trying to hurt anyone. They are trying to get in.",
	},
	slagmatron = {
		known = "She lifts on her back legs before the great blow. The light underneath is the soft part.",
		understood = "The toll was never for the road. She was feeding something under it.",
	},
	warden = {
		known = "It never steps far from the door, and it never strikes first.",
		understood = "The left hand is worn smooth. That is a potter's hand.",
	},
} :: { [string]: Page }
