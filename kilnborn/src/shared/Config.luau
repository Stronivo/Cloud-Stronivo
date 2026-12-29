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
	},
	Economy = {
		NodeRest = 90, -- seconds before the same plant or rock gives again
		GatherXp = 2,
		CraftXp = 6,
		BenchReach = 18,
	},
	World_Events = {
		DayLengthSeconds = 960,
		WeatherMin = 90,
		WeatherMax = 210,
		EruptionMin = 240,
		EruptionMax = 480,
		EruptionDuration = 35,
	},
	Data = {
		StoreName = "Kilnborn_Profiles_v1",
		AutosaveSeconds = 60,
		LockStaleSeconds = 180,
		LoadAttempts = 5,
	},
})
