--!strict
-- Shared data shapes. PlayerData is what DataService persists (JSON-safe only).

export type OwnedPapa = {
	slot: number, -- 1..slot count
	id: string, -- Papas id
	golden: boolean,
	growth: number, -- seconds grown in a base (Config/Growth stages)
	stored: number, -- uncollected coins waiting at the slot
	-- Set while a caught wild baby is still being carried home; such Papas are
	-- never written to the DataStore (DataService.save skips them).
	unconfirmed: boolean?,
}

export type UpgradeLevels = {
	Slots: number,
	LockDuration: number,
	CollectMultiplier: number,
	OfflineEarnings: number,
}

export type DailyState = {
	streak: number, -- days claimed in the current cycle (0..7)
	lastClaim: number, -- os.time() of last claim, 0 = never
}

export type PlayerData = {
	version: number,
	coins: number,
	speed: number,
	rebirths: number,
	treadmillTier: number, -- highest treadmill owned
	unlockedWorlds: { string },
	papas: { OwnedPapa },
	upgrades: UpgradeLevels,
	index: { [string]: boolean }, -- papa ids ever owned
	indexRewards: { [string]: boolean }, -- rarity ids whose completion reward was claimed
	daily: DailyState,
	baseColor: number,
	lastOnline: number,
	totalStolen: number,
	totalEarned: number,
}

-- Snapshot sent to the owning client (subset/derived values for the HUD).
export type ClientState = {
	coins: number,
	speed: number,
	rebirths: number,
	incomePerSecond: number,
	treadmillTier: number,
	unlockedWorlds: { string },
	upgrades: UpgradeLevels,
	index: { [string]: boolean },
	indexRewards: { [string]: boolean },
	slotCount: number,
	daily: DailyState,
}

return nil
