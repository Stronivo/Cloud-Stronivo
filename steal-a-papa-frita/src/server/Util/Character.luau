--!strict
-- Small helpers for reading a player's live character safely.

local Character = {}

function Character.root(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

function Character.humanoid(player: Player): Humanoid?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid
	end
	return nil
end

function Character.position(player: Player): Vector3?
	local root = Character.root(player)
	return if root then root.Position else nil
end

-- Player whose character owns this part (if any).
function Character.playerFromPart(part: BasePart): Player?
	local model = part:FindFirstAncestorOfClass("Model")
	if not model then
		return nil
	end
	return game:GetService("Players"):GetPlayerFromCharacter(model)
end

return Character
