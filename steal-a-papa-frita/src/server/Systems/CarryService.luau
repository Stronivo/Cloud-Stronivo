--!strict
-- Carrying a papa above the head. One carry per player. The carried model is welded
-- to the character; the carry ends when the player reaches their own base
-- ("delivered"), dies / leaves ("dropped") or after an optional timeout ("timeout").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PapaModels = require(Shared.PapaModels)

local MapBuilder = require(script.Parent.MapBuilder)
local Character = require(script.Parent.Parent.Util.Character)

export type EndReason = "delivered" | "dropped" | "timeout" | "cancelled"

export type CarryOptions = {
	kind: "bought" | "stolen" | "found",
	timeout: number?,
	onEnd: (reason: EndReason) -> (),
}

type Carry = {
	model: Model,
	options: CarryOptions,
	startedAt: number,
	connections: { RBXScriptConnection },
	ended: boolean,
}

local CHECK_INTERVAL = 0.2

local CarryService = {}

local carries: { [Player]: Carry } = {}

function CarryService.isCarrying(player: Player): boolean
	return carries[player] ~= nil
end

function CarryService.kindOf(player: Player): string?
	local carry = carries[player]
	return if carry then carry.options.kind else nil
end

local function finish(player: Player, reason: EndReason)
	local carry = carries[player]
	if not carry or carry.ended then
		return
	end
	carry.ended = true
	carries[player] = nil
	for _, connection in carry.connections do
		connection:Disconnect()
	end
	carry.model:Destroy()
	player:SetAttribute("Carrying", nil)
	local character = player.Character
	if character then
		local tag = character:FindFirstChild("ThiefTag")
		if tag then
			tag:Destroy()
		end
		local highlight = character:FindFirstChild("ThiefHighlight")
		if highlight then
			highlight:Destroy()
		end
	end
	task.spawn(carry.options.onEnd, reason)
end

function CarryService.cancel(player: Player, reason: EndReason?)
	finish(player, reason or "cancelled")
end

-- Starts carrying `model` (a PapaModels model, not parented yet). Returns false if
-- the player cannot carry right now.
function CarryService.begin(player: Player, model: Model, options: CarryOptions): boolean
	if carries[player] then
		return false
	end
	local root = Character.root(player)
	local humanoid = Character.humanoid(player)
	if not root or not humanoid then
		return false
	end

	local papaRoot = model.PrimaryPart :: BasePart
	local scale = papaRoot.Size.Y / 2.6 -- carton height at scale 1 is 2.6
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = true
			d.CanCollide = false
			d.CanQuery = false
		elseif d:IsA("ProximityPrompt") or d:IsA("BillboardGui") then
			d:Destroy()
		end
	end
	model:PivotTo(root.CFrame * CFrame.new(0, 3 + PapaModels.FOOT_OFFSET * scale + 0.5, 0))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = papaRoot
	weld.Parent = papaRoot
	model.Parent = player.Character

	local carry: Carry = {
		model = model,
		options = options,
		startedAt = os.clock(),
		connections = {},
		ended = false,
	}
	carries[player] = carry
	player:SetAttribute("Carrying", options.kind)

	table.insert(
		carry.connections,
		humanoid.Died:Connect(function()
			finish(player, "dropped")
		end)
	)
	table.insert(
		carry.connections,
		player.CharacterRemoving:Connect(function()
			finish(player, "dropped")
		end)
	)
	return true
end

function CarryService.init(_self: any)
	Players.PlayerRemoving:Connect(function(player)
		finish(player, "dropped")
	end)
end

function CarryService.start(_self: any)
	task.spawn(function()
		while true do
			task.wait(CHECK_INTERVAL)
			for player, carry in carries do
				local position = Character.position(player)
				local plotIndex = player:GetAttribute("PlotIndex")
				if
					position
					and type(plotIndex) == "number"
					and MapBuilder.isInsidePlot(plotIndex, position)
				then
					finish(player, "delivered")
				elseif
					carry.options.timeout
					and os.clock() - carry.startedAt >= carry.options.timeout
				then
					finish(player, "timeout")
				end
			end
		end
	end)
end

return CarryService
