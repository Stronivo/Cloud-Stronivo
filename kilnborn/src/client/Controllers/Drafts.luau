--!strict
-- Shows where the air rises: slow columns of ash, seed and dust.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldDef = require(ReplicatedStorage:WaitForChild("Shared").WorldDef)
local Motes = require(script.Parent.Parent.Motes)

local Drafts = {}
local REACH = 620

function Drafts.start()
	local columns = {}
	for _, draft in WorldDef.Drafts do
		local ground = math.max(WorldDef.heightAt(draft.x, draft.z), 0)
		local tall = draft.top - ground
		local hot = WorldDef.regionAt(draft.x, draft.z) == "slagmarch"
			or WorldDef.regionAt(draft.x, draft.z) == "greatkiln"
		local box = Motes.box("Draft", Vector3.new(draft.r * 1.3, 8, draft.r * 1.3))
		box.Position = Vector3.new(draft.x, ground + 6, draft.z)
		local motes = Motes.emitter("sparkles", box, {
			Rate = 0,
			Lifetime = NumberRange.new(tall / 34, tall / 24),
			Speed = NumberRange.new(24, 34),
			SpreadAngle = Vector2.new(5, 5),
			Size = Motes.curve(0, 0.3, 0.5, 1.1, 1, 0.3),
			Transparency = Motes.curve(0, 1, 0.08, 0.25, 0.8, 0.45, 1, 1),
			Color = ColorSequence.new(
				if hot then Color3.fromRGB(255, 150, 70) else Color3.fromRGB(255, 238, 196)
			),
			LightEmission = 0.8,
			LightInfluence = 0,
			Brightness = 1.6,
		})
		local haze = Motes.emitter("smoke", box, {
			Rate = 0,
			Lifetime = NumberRange.new(tall / 26),
			Speed = NumberRange.new(24, 28),
			Size = NumberSequence.new(draft.r * 0.5, draft.r * 0.9),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-14, 14),
			Transparency = Motes.curve(0, 1, 0.15, 0.94, 0.7, 0.955, 1, 1),
			Color = ColorSequence.new(
				if hot then Color3.fromRGB(240, 196, 164) else Color3.fromRGB(250, 246, 232)
			),
			LightInfluence = 1,
		})
		table.insert(columns, { at = box.Position, motes = motes, haze = haze })
	end
	while true do
		task.wait(0.5)
		local eye = workspace.CurrentCamera.CFrame.Position
		-- only people with wings need to see them clearly
		local character = Players.LocalPlayer.Character
		local riding = character ~= nil and character:GetAttribute("Mount") ~= nil
		for _, column in columns do
			local near = ((column.at - eye) * Vector3.new(1, 0, 1)).Magnitude < REACH
			column.motes.Rate = if not near then 0 elseif riding then 16 else 6
			column.haze.Rate = if not near then 0 elseif riding then 3 else 1.2
		end
	end
end

return Drafts
