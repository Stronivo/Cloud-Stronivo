--!strict
-- Global tuning numbers and pure formulas (shared so the UI can preview them;
-- the server is the only one that applies them).

local Economy = {}

-- Movement: WalkSpeed grows logarithmically with the Speed stat.
Economy.BASE_WALKSPEED = 16
Economy.WALKSPEED_FACTOR = 9
Economy.MAX_WALKSPEED = 60
Economy.CARRY_SLOWDOWN = 0.75 -- thief carrying a stolen papa
Economy.WILD_CARRY_SLOWDOWN = 0.9 -- carrying a wild baby away from its parent

function Economy.walkSpeed(speed: number): number
	local value = Economy.BASE_WALKSPEED
		+ Economy.WALKSPEED_FACTOR * math.log10(1 + math.max(speed, 0) / 100)
	return math.min(value, Economy.MAX_WALKSPEED)
end

-- Rebirth
Economy.REBIRTH_SPEED_BASE = 1_000_000
Economy.REBIRTH_COINS_BASE = 10_000_000
Economy.REBIRTH_SPEED_BONUS = 0.5 -- +50% Speed gain per rebirth
Economy.REBIRTH_INCOME_BONUS = 0.25 -- +25% income per rebirth

function Economy.rebirthRequirement(rebirths: number): (number, number)
	local n = rebirths + 1
	return Economy.REBIRTH_SPEED_BASE * n, Economy.REBIRTH_COINS_BASE * n
end

function Economy.speedMultiplier(rebirths: number): number
	return 1 + Economy.REBIRTH_SPEED_BONUS * rebirths
end

function Economy.incomeMultiplier(rebirths: number): number
	return 1 + Economy.REBIRTH_INCOME_BONUS * rebirths
end

-- Speed sources
Economy.TRACK_LAP_BONUS = 50 -- Speed per lap, multiplied by owned treadmill tier^2
Economy.TRACK_MIN_LAP_SECONDS = 6
Economy.ORB_SPEED = 25 -- per orb, multiplied by owned treadmill tier^2
Economy.ORB_MAX = 18
Economy.ORB_PER_WORLD = 8
Economy.ORB_RESPAWN = 8
Economy.ORB_PICKUP_DISTANCE = 12

-- Conveyor
Economy.CONVEYOR_MAX_PAPAS = 8
Economy.CONVEYOR_SPAWN_INTERVAL = 3
Economy.CONVEYOR_SPEED = 6 -- studs per second
Economy.BUY_DISTANCE = 14
Economy.CARRY_AUTO_DELIVER = 60 -- seconds

-- Selling Papas from your base (shared so the Manage window shows the same price
-- the server pays). Value = 30% of the shop price (at least 30 s of income), more
-- for older and golden Papas. Stored cash in the slot is paid out on top.
Economy.SELL_RATE = 0.3
Economy.SELL_MIN_INCOME_SECONDS = 30
Economy.SELL_STAGE_BONUS = table.freeze({ 1, 1.5, 2 }) -- Baby, Teen, Adult

function Economy.sellValue(
	price: number,
	income: number,
	stageIndex: number,
	golden: boolean
): number
	local base = math.max(price * Economy.SELL_RATE, income * Economy.SELL_MIN_INCOME_SECONDS)
	local bonus = Economy.SELL_STAGE_BONUS[stageIndex] or 1
	return math.floor(base * bonus * (if golden then 2 else 1))
end

-- Stealing
Economy.STEAL_HOLD_SECONDS = 2.5
Economy.STEAL_COOLDOWN = 30
Economy.STOLEN_CARRY_TIMEOUT = 75 -- seconds; then the stolen Papa runs back to its owner
Economy.LOCK_COOLDOWN = 60
Economy.NEW_PLAYER_PROTECTION = 5 * 60

-- Income
Economy.INCOME_TICK = 1
Economy.SLOT_STORAGE_CAP_SECONDS = 4 * 60 * 60 -- a slot stores at most 4 h of income

-- Most cash a slot can hold: 4 h of the Papa's normal income (golden and rebirth
-- included; temporary event multipliers are not, so an event never raises the cap).
function Economy.slotStorageCap(
	income: number,
	stageIncome: number,
	goldenMultiplier: number, -- Papas.GOLDEN_MULTIPLIER for golden Papas, else 1
	rebirthMultiplier: number
): number
	return income
		* stageIncome
		* goldenMultiplier
		* rebirthMultiplier
		* Economy.SLOT_STORAGE_CAP_SECONDS
end

-- Daily rewards (7-day cycle)
export type DailyReward = { kind: "Coins" | "SpeedBoost" | "Papa", amount: number }
Economy.DAILY = table.freeze({
	table.freeze({ kind = "Coins", amount = 500 } :: DailyReward),
	table.freeze({ kind = "Coins", amount = 2_500 } :: DailyReward),
	table.freeze({ kind = "SpeedBoost", amount = 300 } :: DailyReward), -- seconds of x2 Speed
	table.freeze({ kind = "Coins", amount = 15_000 } :: DailyReward),
	table.freeze({ kind = "SpeedBoost", amount = 600 } :: DailyReward),
	table.freeze({ kind = "Coins", amount = 100_000 } :: DailyReward),
	table.freeze({ kind = "Papa", amount = 1 } :: DailyReward), -- random Rare papa
})
Economy.DAILY_WINDOW = 48 * 60 * 60 -- miss more than this and the streak resets
Economy.DAILY_COOLDOWN = 20 * 60 * 60

-- Leaderboards
Economy.LEADERBOARD_REFRESH = 120
Economy.LEADERBOARD_SIZE = 50

-- Base customisation
Economy.BASE_COLORS = table.freeze({
	Color3.fromRGB(255, 194, 26),
	Color3.fromRGB(226, 50, 31),
	Color3.fromRGB(76, 217, 100),
	Color3.fromRGB(47, 164, 255),
	Color3.fromRGB(180, 76, 255),
	Color3.fromRGB(255, 120, 190),
})

return table.freeze(Economy)
