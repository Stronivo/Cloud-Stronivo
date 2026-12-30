--!strict
-- Small helpers for particles made in code.
local Motes = {}
local ART = "rbxasset://textures/particles/"

-- A flat list of time, value pairs as a sequence.
function Motes.curve(...: number): NumberSequence
	local points, list = {}, { ... }
	for i = 1, #list, 2 do
		table.insert(points, NumberSequenceKeypoint.new(list[i], list[i + 1]))
	end
	return NumberSequence.new(points)
end

function Motes.emitter(art: string, parent: Instance?, props: { [string]: any }): ParticleEmitter
	local made = Instance.new("ParticleEmitter")
	made.Texture = ART .. art .. "_main.dds"
	for key, value in props do
		(made :: any)[key] = value
	end
	made.Parent = parent
	return made
end

-- An unseen part to emit from.
function Motes.box(name: string, size: Vector3, parent: Instance?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.CastShadow, part.Transparency, part.Size = false, 1, size
	part.Parent = parent or workspace
	return part
end

return Motes
