--!strict
-- Procedural idle animations for papas sitting in bases (client-only, so it costs
-- no network). Only papas near the camera animate.

local RunService = game:GetService("RunService")

local PapaAnimator = {}

local RANGE = 140
local UPDATE_INTERVAL = 1 / 30

type Entry = { model: Model, base: CFrame, anim: string, phase: number }

local entries: { [Model]: Entry } = {}

local function offset(anim: string, t: number): CFrame
	if anim == "bob" then
		return CFrame.new(0, math.sin(t * 2) * 0.25, 0)
	elseif anim == "bounce" then
		return CFrame.new(0, math.abs(math.sin(t * 4)) * 0.9, 0)
	elseif anim == "spin" then
		return CFrame.Angles(0, t * 2, 0)
	elseif anim == "shake" then
		return CFrame.new(math.sin(t * 40) * 0.06, 0, math.cos(t * 37) * 0.06)
	elseif anim == "sway" then
		return CFrame.Angles(0, 0, math.sin(t * 1.6) * 0.12)
	elseif anim == "float" then
		return CFrame.new(0, 0.6 + math.sin(t * 1.5) * 0.4, 0)
			* CFrame.Angles(0, math.sin(t * 0.7) * 0.4, 0)
	elseif anim == "flex" then
		local s = math.sin(t * 3)
		return CFrame.new(0, math.max(s, 0) * 0.3, 0) * CFrame.Angles(0, 0, s * 0.05)
	elseif anim == "dance" then
		return CFrame.new(math.sin(t * 3) * 0.3, math.abs(math.sin(t * 6)) * 0.4, 0)
			* CFrame.Angles(0, math.sin(t * 3) * 0.5, 0)
	elseif anim == "sob" then
		return CFrame.new(0, math.abs(math.sin(t * 9)) * 0.1, 0)
			* CFrame.Angles(math.sin(t * 9) * 0.04, 0, 0)
	end
	return CFrame.identity
end

local function track(model: Model)
	local anim = model:GetAttribute("Anim")
	if type(anim) ~= "string" or entries[model] then
		return
	end
	entries[model] =
		{ model = model, base = model:GetPivot(), anim = anim, phase = math.random() * 10 }
	model.AncestryChanged:Connect(function(_, parent)
		if not parent then
			entries[model] = nil
		end
	end)
end

function PapaAnimator.start(_self: any)
	local map = workspace:WaitForChild("PapaMap", 30)
	local papas = map and map:WaitForChild("Papas", 30)
	if not papas then
		return
	end
	for _, child in papas:GetChildren() do
		if child:IsA("Model") then
			task.defer(track, child)
		end
	end
	papas.ChildAdded:Connect(function(child)
		if child:IsA("Model") then
			-- Wait for the server to place it before remembering its base CFrame.
			task.delay(0.2, track, child)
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
		local cameraPosition = camera.CFrame.Position
		local t = os.clock()
		for model, entry in entries do
			if (entry.base.Position - cameraPosition).Magnitude < RANGE and model.PrimaryPart then
				model:PivotTo(entry.base * offset(entry.anim, t + entry.phase))
			end
		end
	end)
end

return PapaAnimator
