--!strict
-- Waterfalls: sheets of foam that bend over the edge and run down, two layers
-- at different speeds so the pattern never repeats.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldDef = require(ReplicatedStorage:WaitForChild("Shared").WorldDef)
local Surfaces = require(script.Parent.Surfaces)

local Falls = {}
local STEPS = 9
local REACH = 1500
local LAYERS = {
	{ speed = 34, tall = 46, wide = 1, push = 0, clear = 0.12 },
	{ speed = 47, tall = 71, wide = 0.82, push = 0.7, clear = 0.4 },
}

type Flow = { texture: Texture, along: number, speed: number, tall: number }
type Fall = { at: Vector3, flows: { Flow } }
local falls: { [Instance]: Fall } = {}

local function hang(model: Instance)
	local lip, foot = model:GetAttribute("Lip"), model:GetAttribute("Foot")
	local width, foam = model:GetAttribute("Width"), Surfaces.pictures.foam
	if falls[model] or not (foam and lip and foot and width) then
		return
	end
	local out = (foot - lip) * Vector3.new(1, 0, 1)
	local ahead = if out.Magnitude > 0.1 then out.Unit else Vector3.xAxis
	local drop = lip.Y - foot.Y
	local fall: Fall = { at = (lip + foot) / 2, flows = {} }
	local side = ahead:Cross(Vector3.yAxis)
	for index, layer in LAYERS do
		local along, low = 0, math.huge
		-- thrown clear of the edge, but where the cliff leans out it runs down the rock
		local function at(s: number): Vector3
			local spot = lip + ahead * (out.Magnitude * s + layer.push * math.min(1, s * 4) - 2 * (1 - s) ^ 4)
			local ground = WorldDef.heightAt(spot.X, spot.Z) + 1.4 + layer.push
			low = math.min(low, math.max(lip.Y - drop * s * s, if ground < lip.Y + 3 then ground else -100))
			return Vector3.new(spot.X, low, spot.Z)
		end
		local b = at(0)
		for i = 1, STEPS do
			local a = b
			b = at((i / STEPS) ^ 0.8)
			local down = b - a
			local wide = width * layer.wide * (1 + 0.22 * i / STEPS)
			local part = Instance.new("Part")
			part.Name = "Water" .. index
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.CastShadow, part.Transparency = false, 1
			part.Size = Vector3.new(wide, down.Magnitude * 1.01, 0.05)
			part.CFrame = CFrame.fromMatrix((a + b) / 2, side, -down.Unit)
			-- only the falls from the isles can be seen from behind
			for _, face in
				if drop > 100 then { Enum.NormalId.Front, Enum.NormalId.Back } else { Enum.NormalId.Front }
			do
				local texture = Instance.new("Texture")
				texture.Face = face
				texture.TextureContent = foam
				texture.StudsPerTileU, texture.StudsPerTileV = wide, layer.tall
				texture.Transparency = layer.clear
				texture.Color3 = Color3.fromRGB(236, 246, 244)
				texture.ZIndex = index
				texture.Parent = part
				table.insert(
					fall.flows,
					{ texture = texture, along = along, speed = layer.speed, tall = layer.tall }
				)
			end
			part.Parent = model
			along += down.Magnitude
		end
	end
	falls[model] = fall
end

function Falls.start()
	while not Surfaces.ready do
		task.wait(0.1)
	end
	CollectionService:GetInstanceAddedSignal("Fall"):Connect(hang)
	CollectionService:GetInstanceRemovedSignal("Fall"):Connect(function(model)
		falls[model] = nil
	end)
	for _, model in CollectionService:GetTagged("Fall") do
		hang(model)
	end
	RunService.PreRender:Connect(function()
		local eye, now = workspace.CurrentCamera.CFrame, os.clock()
		for _, fall in falls do
			local to = fall.at - eye.Position
			-- only those near and in front
			if to.Magnitude < REACH and (to.Magnitude < 200 or to.Unit:Dot(eye.LookVector) > 0.3) then
				for _, flow in fall.flows do
					flow.texture.OffsetStudsV = (flow.along - now * flow.speed) % flow.tall
				end
			end
		end
	end)
end

return Falls
