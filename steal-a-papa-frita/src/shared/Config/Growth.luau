--!strict
-- Papas grow up in your base. Every Papa arrives as a Baby; the older it gets,
-- the bigger it is and the more cash it makes. Only Babies can be stolen.
-- growth = seconds spent growing in a base (saved per Papa).

export type Stage = {
	id: string,
	label: string,
	at: number, -- growth seconds needed to reach this stage
	scale: number, -- model scale
	income: number, -- income multiplier
	color: Color3,
}

local STAGES: { Stage } = {
	{
		id = "Baby",
		label = "BABY",
		at = 0,
		scale = 0.55,
		income = 1,
		color = Color3.fromRGB(150, 220, 255),
	},
	{
		id = "Teen",
		label = "TEEN",
		at = 180,
		scale = 0.8,
		income = 2.5,
		color = Color3.fromRGB(140, 240, 140),
	},
	{
		id = "Adult",
		label = "ADULT",
		at = 600,
		scale = 1,
		income = 5,
		color = Color3.fromRGB(255, 210, 70),
	},
}

local Growth = {}

Growth.STAGES = table.freeze(STAGES)

function Growth.stageIndex(growth: number): number
	local index = 1
	for i, stage in STAGES do
		if growth >= stage.at then
			index = i
		end
	end
	return index
end

function Growth.stage(growth: number): Stage
	return STAGES[Growth.stageIndex(growth)]
end

-- Seconds until the next stage, or nil when fully grown.
function Growth.nextIn(growth: number): number?
	local nextStage = STAGES[Growth.stageIndex(growth) + 1]
	return if nextStage then nextStage.at - growth else nil
end

function Growth.stealable(growth: number): boolean
	return Growth.stageIndex(growth) == 1
end

return table.freeze(Growth)
