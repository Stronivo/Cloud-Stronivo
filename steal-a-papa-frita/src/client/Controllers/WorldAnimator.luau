--!strict
-- Ambient motion of the world, client-only (no network cost):
--   tag "Spin"  : a Model turning round its WorldPivot (attributes SpinSpeed rad/s,
--                 SpinAxis local Vector3), e.g. windmill blades, factory gears
--   tag "Pulse" : a neon part breathing (transparency 0..0.35)
-- Only things near the camera are updated. Works with streaming: tagged instances
-- are picked up when they stream in and dropped when they stream out.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local WorldAnimator = {}

local RANGE = 400
local UPDATE_INTERVAL = 1 / 30

type Spinner = { model: Model, base: CFrame, speed: number, axis: Vector3 }

local spinners: { [Model]: Spinner } = {}
local pulsers: { [BasePart]: number } = {}

local function addSpinner(instance: Instance)
	if not instance:IsA("Model") or spinners[instance] then
		return
	end
	local speed = instance:GetAttribute("SpinSpeed")
	local axis = instance:GetAttribute("SpinAxis")
	spinners[instance] = {
		model = instance,
		base = instance:GetPivot(),
		speed = if type(speed) == "number" then speed else 1,
		axis = if typeof(axis) == "Vector3" and axis.Magnitude > 0
			then axis.Unit
			else Vector3.yAxis,
	}
end

local function addPulser(instance: Instance)
	if instance:IsA("BasePart") then
		pulsers[instance] = math.random() * 10
	end
end

function WorldAnimator.start(_self: any)
	for _, instance in CollectionService:GetTagged("Spin") do
		addSpinner(instance)
	end
	for _, instance in CollectionService:GetTagged("Pulse") do
		addPulser(instance)
	end
	CollectionService:GetInstanceAddedSignal("Spin"):Connect(addSpinner)
	CollectionService:GetInstanceRemovedSignal("Spin"):Connect(function(instance)
		if instance:IsA("Model") then
			spinners[instance] = nil
		end
	end)
	CollectionService:GetInstanceAddedSignal("Pulse"):Connect(addPulser)
	CollectionService:GetInstanceRemovedSignal("Pulse"):Connect(function(instance)
		if instance:IsA("BasePart") then
			pulsers[instance] = nil
		end
	end)

	local accumulator = 0
	RunService.RenderStepped:Connect(function(dt)
		accumulator += dt
		if accumulator < UPDATE_INTERVAL then
			return
		end
		accumulator = 0
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local eye = camera.CFrame.Position
		local t = os.clock()
		for model, spinner in spinners do
			if not model.Parent then
				spinners[model] = nil
			elseif (spinner.base.Position - eye).Magnitude < RANGE then
				model:PivotTo(spinner.base * CFrame.fromAxisAngle(spinner.axis, t * spinner.speed))
			end
		end
		for part, phase in pulsers do
			if not part.Parent then
				pulsers[part] = nil
			elseif (part.Position - eye).Magnitude < RANGE then
				part.Transparency = 0.175 + math.sin(t * 2.2 + phase) * 0.175
			end
		end
	end)
end

return WorldAnimator
