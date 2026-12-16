--!strict
-- The giant Papa Frita mascot on the plaza (PapaMap.Home.Mascot): bobs, sways,
-- turns a little to look round and waves both arms. Client-only; the server copy
-- stays still.

local RunService = game:GetService("RunService")

local MascotController = {}

type Arm = { model: Model, rel: CFrame, side: number }

local function freeArms(mascot: Model): { Arm }
	local arms: { Arm } = {}
	local root = mascot.PrimaryPart
	if not root then
		return arms
	end
	for _, name in { "ArmL", "ArmR" } do
		local arm = mascot:FindFirstChild(name)
		if arm and arm:IsA("Model") then
			for _, d in arm:GetDescendants() do
				if d:IsA("WeldConstraint") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			table.insert(arms, {
				model = arm,
				rel = root.CFrame:ToObjectSpace(arm:GetPivot()),
				side = if name == "ArmL" then -1 else 1,
			})
		end
	end
	return arms
end

function MascotController.start(_self: any)
	local map = workspace:WaitForChild("PapaMap", 60)
	local home = map and map:WaitForChild("Home", 60)
	local mascot = home and home:WaitForChild("Mascot", 60)
	if not mascot or not mascot:IsA("Model") then
		return
	end
	local scale = mascot:GetAttribute("MascotScale")
	local k = if type(scale) == "number" then scale else 1
	-- wait for the model (mesh swap included) to settle before remembering its pose
	task.wait(1)
	local base = mascot:GetPivot()
	local arms = freeArms(mascot)
	RunService.RenderStepped:Connect(function()
		if not mascot.Parent or not mascot.PrimaryPart then
			return
		end
		local camera = workspace.CurrentCamera
		if camera and (camera.CFrame.Position - base.Position).Magnitude > 900 then
			return
		end
		local t = os.clock()
		local bob = math.abs(math.sin(t * 1.6)) * 0.35 * k
		local look = math.sin(t * 0.35) * 0.35
		local lean = math.sin(t * 1.6) * 0.04
		mascot:PivotTo(base * CFrame.new(0, bob, 0) * CFrame.Angles(0, look, lean))
		local root = mascot.PrimaryPart :: BasePart
		for _, arm in arms do
			local wave = math.sin(t * 3 + arm.side) * 0.5
			arm.model:PivotTo(root.CFrame * arm.rel * CFrame.Angles(0, 0, arm.side * wave))
		end
	end)
end

return MascotController
