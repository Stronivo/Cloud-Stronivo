--!strict
-- Types that cross the client/server boundary or describe saved data.

-- Saved in the DataStore. Bump `version` and migrate in DataService when the shape changes.
export type Profile = {
	version: number,
	coins: number,
	stage: number, -- current checkpoint (0 = lobby)
	maxStage: number, -- highest checkpoint ever reached (first-clear rewards)
	wins: number,
	speedLevel: number,
	owned: { [string]: boolean },
	equippedTrail: string?,
	receipts: { string }, -- processed Robux purchase ids (idempotency)
}

-- What the client is told about its own player.
export type ClientState = {
	coins: number,
	stage: number,
	maxStage: number,
	stageCount: number,
	wins: number,
	speedLevel: number,
	owned: { [string]: boolean },
	equippedTrail: string?,
}

export type ShopAction = "buyTrail" | "equipTrail" | "unequipTrail" | "buySpeed" | "restart"

export type ShopResult = {
	ok: boolean,
	message: string,
}

return nil
