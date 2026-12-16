--!strict
-- The 25 Papa Frita characters, from the official character sheet ("Collection 25
-- Papa Fritas"). Visual fields drive PapaModels; economy fields (price, income) are
-- read by the server only from here, never from the client.
--
-- assetId: a generated 3D model (Roblox asset) that replaces the procedural model
-- once it loads. Characters without one use the procedural potato in the same style.

export type Mood = "happy" | "angry" | "sleepy" | "cool" | "smug" | "evil"
export type Anim = "bob" | "bounce" | "spin" | "shake" | "sway" | "float" | "flex" | "dance" | "sob"

export type PapaDef = {
	id: string,
	name: string,
	rarity: string,
	world: string, -- zone id from Config/Worlds (where its wild family lives) or "Secret"
	price: number,
	income: number, -- coins per second
	scale: number,
	body: Color3, -- potato skin
	material: Enum.Material?, -- body material (default SmoothPlastic)
	mood: Mood,
	acc: { string }, -- accessory keys, see PapaModels
	anim: Anim,
	quip: string, -- shown in the Collection
	assetId: number?,
}

local POTATO = Color3.fromRGB(250, 196, 64)
local GOLD = Color3.fromRGB(255, 200, 45)

local LIST: { PapaDef } = {
	-- COMMON ----------------------------------------------------------------
	{
		id = "PapaClassic",
		name = "Papa Classic",
		rarity = "Common",
		world = "Farm",
		price = 25,
		income = 1,
		scale = 1,
		body = POTATO,
		mood = "happy",
		acc = {},
		anim = "bob",
		quip = "The original. Freshly dug, always smiling.",
		assetId = 83746096543502,
	},
	{
		id = "CaptainPapa",
		name = "Captain Papa",
		rarity = "Common",
		world = "Farm",
		price = 60,
		income = 2,
		scale = 1,
		body = POTATO,
		mood = "happy",
		acc = { "tricorn", "eyepatch" },
		anim = "sway",
		quip = "Sails the seven fryers.",
		assetId = 94576152022052,
	},
	{
		id = "BabyPotato",
		name = "Baby Potato",
		rarity = "Common",
		world = "Farm",
		price = 120,
		income = 4,
		scale = 0.8,
		body = POTATO,
		mood = "happy",
		acc = { "pacifier" },
		anim = "bounce",
		quip = "Small spud, big dreams.",
		assetId = 82650606375308,
	},
	{
		id = "SleepyPapa",
		name = "Sleepy Papa",
		rarity = "Common",
		world = "Farm",
		price = 250,
		income = 8,
		scale = 1,
		body = POTATO,
		mood = "sleepy",
		acc = { "zzz" },
		anim = "sway",
		quip = "Five more minutes in the bag.",
		assetId = 77234439557532,
	},
	-- UNCOMMON --------------------------------------------------------------
	{
		id = "AngryPapa",
		name = "Angry Papa",
		rarity = "Uncommon",
		world = "Desert",
		price = 600,
		income = 18,
		scale = 1,
		body = Color3.fromRGB(246, 176, 58),
		mood = "angry",
		acc = {},
		anim = "shake",
		quip = "Someone ate the last fry.",
		assetId = 102734099033031,
	},
	{
		id = "NinjaPapa",
		name = "Ninja Papa",
		rarity = "Uncommon",
		world = "Desert",
		price = 1_200,
		income = 35,
		scale = 1,
		body = POTATO,
		mood = "angry",
		acc = { "ninjamask" },
		anim = "spin",
		quip = "You never saw it coming. Or leaving.",
		assetId = 77464143791280,
	},
	{
		id = "SirPotato",
		name = "Sir Potato",
		rarity = "Uncommon",
		world = "Desert",
		price = 2_500,
		income = 70,
		scale = 1,
		body = POTATO,
		mood = "smug",
		acc = { "tophat", "mustache" },
		anim = "sway",
		quip = "Eats fries with a knife and fork.",
		assetId = 119476945738195,
	},
	{
		id = "PapaCowboy",
		name = "Papa Cowboy",
		rarity = "Uncommon",
		world = "Desert",
		price = 5_000,
		income = 140,
		scale = 1,
		body = POTATO,
		mood = "happy",
		acc = { "cowboyhat", "bandana", "mustache" },
		anim = "sway",
		quip = "Fastest spud in the desert.",
		assetId = 130104851472286,
	},
	-- RARE ------------------------------------------------------------------
	{
		id = "SuperPapa",
		name = "Super Papa",
		rarity = "Rare",
		world = "Candy",
		price = 12_000,
		income = 300,
		scale = 1,
		body = POTATO,
		mood = "happy",
		acc = { "heromask", "cape" },
		anim = "flex",
		quip = "Faster than a speeding fryer.",
		assetId = 88001209463070,
	},
	{
		id = "GoldenPotato",
		name = "Golden Potato",
		rarity = "Rare",
		world = "Candy",
		price = 25_000,
		income = 600,
		scale = 1,
		body = GOLD,
		material = Enum.Material.Foil,
		mood = "happy",
		acc = { "smallcrown", "sparkle" },
		anim = "float",
		quip = "Shines brighter than the desert sun.",
		assetId = 126706119080019,
	},
	{
		id = "PiratePapa",
		name = "Pirate Papa",
		rarity = "Rare",
		world = "Candy",
		price = 60_000,
		income = 1_300,
		scale = 1,
		body = POTATO,
		mood = "happy",
		acc = { "redbandana", "eyepatch" },
		anim = "sway",
		quip = "Arr! Where be the ketchup?",
		assetId = 88963688233163,
	},
	{
		id = "DiscoPapa",
		name = "Disco Papa",
		rarity = "Rare",
		world = "Candy",
		price = 120_000,
		income = 2_500,
		scale = 1,
		body = POTATO,
		mood = "cool",
		acc = { "discoglasses", "discoball" },
		anim = "dance",
		quip = "Only dances to potato pop.",
		assetId = 100536561174264,
	},
	-- EPIC ------------------------------------------------------------------
	{
		id = "KingPotato",
		name = "King Potato",
		rarity = "Epic",
		world = "Frozen",
		price = 300_000,
		income = 6_000,
		scale = 1.1,
		body = POTATO,
		mood = "happy",
		acc = { "crown", "royalcape", "mustache" },
		anim = "bob",
		quip = "Long live the king of the fryer.",
		assetId = 114176874862333,
	},
	{
		id = "ShadowPapa",
		name = "Shadow Papa",
		rarity = "Epic",
		world = "Frozen",
		price = 600_000,
		income = 11_000,
		scale = 1,
		body = Color3.fromRGB(40, 30, 60),
		mood = "evil",
		acc = { "glowingeyes", "aura" },
		anim = "float",
		quip = "It lives at the bottom of the bag.",
		assetId = 102458916307923,
	},
	{
		id = "FrozenPapa",
		name = "Frozen Papa",
		rarity = "Epic",
		world = "Frozen",
		price = 1_200_000,
		income = 20_000,
		scale = 1,
		body = Color3.fromRGB(150, 215, 255),
		material = Enum.Material.Glass,
		mood = "happy",
		acc = { "icecrown", "frost" },
		anim = "float",
		quip = "Cold outside, crispy inside.",
		assetId = 80380125848952,
	},
	{
		id = "FirePotato",
		name = "Fire Potato",
		rarity = "Epic",
		world = "Mushroom",
		price = 2_500_000,
		income = 38_000,
		scale = 1,
		body = Color3.fromRGB(255, 140, 40),
		mood = "happy",
		acc = { "flames" },
		anim = "bounce",
		quip = "Fried at 1200 degrees.",
		assetId = 109054719941825,
	},
	-- LEGENDARY -------------------------------------------------------------
	{
		id = "DiamondPapa",
		name = "Diamond Papa",
		rarity = "Legendary",
		world = "Mushroom",
		price = 6_000_000,
		income = 90_000,
		scale = 1.1,
		body = Color3.fromRGB(170, 230, 255),
		material = Enum.Material.Glass,
		mood = "happy",
		acc = { "crown", "sparkle" },
		anim = "float",
		quip = "Forged under a mountain of salt.",
		assetId = 116276807627309,
	},
	{
		id = "CyberPotato",
		name = "Cyber Potato",
		rarity = "Legendary",
		world = "Mushroom",
		price = 12_000_000,
		income = 160_000,
		scale = 1.1,
		body = POTATO,
		mood = "happy",
		acc = { "visor", "headphones" },
		anim = "dance",
		quip = "Downloaded the fries. All of them.",
		assetId = 111921348110672,
	},
	{
		id = "MegaPapa",
		name = "Mega Papa",
		rarity = "Legendary",
		world = "Jungle",
		price = 25_000_000,
		income = 300_000,
		scale = 1.25,
		body = POTATO,
		mood = "angry",
		acc = { "headband", "cape", "muscles" },
		anim = "flex",
		quip = "Lifts sacks of potatoes for fun.",
		assetId = 95968523840370,
	},
	{
		id = "DarkEmperor",
		name = "Dark Emperor",
		rarity = "Legendary",
		world = "Jungle",
		price = 50_000_000,
		income = 550_000,
		scale = 1.2,
		body = Color3.fromRGB(55, 40, 80),
		mood = "evil",
		acc = { "darkcrown", "darkcape", "glowingeyes" },
		anim = "float",
		quip = "Rules the dark side of the fryer.",
		assetId = 115565742641650,
	},
	-- MYTHIC ----------------------------------------------------------------
	{
		id = "ElPapador",
		name = "El Papador",
		rarity = "Mythic",
		world = "Jungle",
		price = 150_000_000,
		income = 1_500_000,
		scale = 1.2,
		body = GOLD,
		material = Enum.Material.Foil,
		mood = "cool",
		acc = { "sunglasses", "goldchain", "smallcrown" },
		anim = "dance",
		quip = "Solid gold. Solid swagger.",
	},
	{
		id = "PapaSupremo",
		name = "Papa Supremo",
		rarity = "Mythic",
		world = "Volcano",
		price = 300_000_000,
		income = 2_800_000,
		scale = 1.25,
		body = POTATO,
		mood = "happy",
		acc = { "crown", "royalcape", "scepter" },
		anim = "bob",
		quip = "Supreme ruler of every fryer.",
		assetId = 91318176679543,
	},
	{
		id = "CosmicPotato",
		name = "Cosmic Potato",
		rarity = "Mythic",
		world = "Volcano",
		price = 600_000_000,
		income = 5_000_000,
		scale = 1.2,
		body = Color3.fromRGB(90, 50, 170),
		material = Enum.Material.Neon,
		mood = "happy",
		acc = { "orbit", "sparkle" },
		anim = "float",
		quip = "Contains 4 constellations and sea salt.",
		assetId = 119706140929071,
	},
	-- SECRET ----------------------------------------------------------------
	{
		id = "ForgottenPapa",
		name = "The Forgotten Papa",
		rarity = "Secret",
		world = "Secret",
		price = 0, -- caught in the hidden room under the pyramid
		income = 8_000_000,
		scale = 1.2,
		body = Color3.fromRGB(120, 170, 255),
		material = Enum.Material.Glass,
		mood = "happy",
		acc = { "ghostwings", "icecrown", "aura" },
		anim = "float",
		quip = "Found in a place that doesn't exist.",
	},
	{
		id = "UltimatePapa",
		name = "Ultimate Papa",
		rarity = "Secret",
		world = "Secret",
		price = 1_000_000_000, -- appears during the Secret Fry event
		income = 15_000_000,
		scale = 1.3,
		body = GOLD,
		material = Enum.Material.Foil,
		mood = "cool",
		acc = { "sunglasses", "angelwings", "halo", "crown" },
		anim = "float",
		quip = "The last fry you will ever need.",
	},
}

local BY_ID: { [string]: PapaDef } = {}
for _, def in LIST do
	assert(BY_ID[def.id] == nil, "duplicate papa id " .. def.id)
	BY_ID[def.id] = def
	table.freeze(def.acc)
	table.freeze(def)
end

local Papas = {}

Papas.LIST = table.freeze(LIST)

-- Ids used by specific systems.
Papas.SECRET_ROOM = "ForgottenPapa"
Papas.SECRET_EVENT = "UltimatePapa"
Papas.STATUE = "PapaClassic"

function Papas.get(id: string): PapaDef?
	return BY_ID[id]
end

function Papas.forWorld(world: string): { PapaDef }
	local result = {}
	for _, def in LIST do
		if def.world == world then
			table.insert(result, def)
		end
	end
	return result
end

-- Everything that can roll on the shop belt (secret Papas never do).
function Papas.forShop(): { PapaDef }
	local result = {}
	for _, def in LIST do
		if def.world ~= "Secret" then
			table.insert(result, def)
		end
	end
	return result
end

-- Golden variants (Golden Rain event) earn this much more.
Papas.GOLDEN_MULTIPLIER = 2

return table.freeze(Papas)
