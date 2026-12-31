--!strict
-- Every tunable number in one place. Clients can read this file; the server
-- is still the only side that applies any of it.
return table.freeze({
	World = {
		Size = 2048, -- studs, square, centred on the origin
		WaterLevel = 0,
		Voxel = 4,
		Seed = 7319,
	},
	Lobby = {
		Squares = 4,
		Seats = 4,
		Wait = 30, -- seconds from the first person in
		FullWait = 3, -- once every seat is taken
		Side = 14,
	},
	Vitals = {
		MaxHealth = 100,
		MaxStamina = 100,
		StaminaRegen = 14,
		SprintCost = 11,
		DodgeCost = 18,
		WalkSpeed = 16,
		SprintSpeed = 26,
		RegenDelay = 6,
		HealthRegen = 2.5,
		MaxAir = 45,
		DrownDamage = 8,
	},
	Combat = {
		MeleeArc = 0.25, -- minimum dot product between facing and target
		ShotRange = 260,
		CritChance = 0.1,
		CritMultiplier = 1.8,
		DodgeIFrames = 0.45,
		DodgeCooldown = 0.9,
		BlockReduction = 0.65,
	},
	Mount = {
		BondNeeded = 3, -- treats before a wild mount accepts a rider
		CallCooldown = 4,
		MaxSpeedTolerance = 1.6,
		SitHeight = 1.1, -- rider's root above the saddle
		Cruise = 0.62, -- share of top speed without boosting
		TrotFloor = 14,
		FlyCost = 3,
		BoostCost = 8,
		Regen = 16,
		DiveGain = 0.35, -- extra speed a long dive can build up
		GlideRegen = 6, -- wings folded, falling: the animal rests
		RollCost = 14,
		RollCooldown = 1.1,
		TrustEvery = 22, -- studs ridden for one point of trust
		CatchSpeed = 70, -- how fast a friend must be falling to be caught
	},
	Company = { -- walking with the small one
		Full = 100,
		RainLoss = 6, -- warmth a second, alone in the rain
		NearShare = 0.8, -- of that loss with somebody within NearReach
		NearReach = 9,
		CarriedShare = 0.42,
		DryShare = 0.5, -- before the first fire the shawl is still dry
		FireGain = 24,
		FireReach = 13,
		Speed = 13,
		CarryPace = 10.5, -- how fast you walk with it in your arms
		Follow = 5.5, -- it stops this close to you
		Lost = 60, -- further than this it sits down and waits
		Revived = 60, -- warmth it starts again with at the last fire
	},
	Economy = {
		NodeRest = 90, -- seconds before the same plant or rock gives again
		GatherXp = 2,
		CraftXp = 6,
		BenchReach = 18,
	},
	Sky = {
		DayLength = 960, -- seconds from one dawn to the next
		NightShare = 0.3,
		Dawn = 5.5,
		Dusk = 19,
		FirstHour = 8.3, -- a new server starts in the morning
		WeatherLength = 150,
		WeatherBlend = 30,
		EruptionEvery = 420,
		EruptionFirst = 150, -- no eruption sooner than this into each stretch
		EruptionLength = 45,
		Tremor = 5, -- rumbling before the blast
		CinderReach = 620, -- studs from the crater
		CinderEvery = 1.1, -- seconds between cinders for each player in reach
		CinderFall = 1.7,
		CinderRadius = 7,
		CinderDamage = 16,
	},
	Data = {
		StoreName = "Kilnborn_Profiles_v1",
		AutosaveSeconds = 60,
		LockStaleSeconds = 180,
		LoadAttempts = 5,
	},
})
