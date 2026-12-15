--!strict
-- Speed feel: wider FOV and a trail as WalkSpeed grows; highlights the next gate
-- on the speed track.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Parent.UI.Theme)

local SpeedFX = {}

local player = Players.LocalPlayer
local BASE_FOV = 70

local function addTrail(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") then
		return
	end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1.5, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Name = "SpeedTrail"
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(Theme.Gold, Theme.Ketchup)
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.Lifetime = 0.35
	trail.LightEmission = 0.6
	trail.Enabled = false
	trail.Parent = root
end

local function highlightGate()
	local map = workspace:FindFirstChild("PapaMap")
	local hub = map and map:FindFirstChild("Hub")
	local track = hub and hub:FindFirstChild("SpeedTrack")
	if not track then
		return
	end
	local nextGate = player:GetAttribute("NextGate")
	for _, child in track:GetChildren() do
		if child:IsA("BasePart") and child.Name == "Gate" .. tostring(nextGate) then
			child.LocalTransparencyModifier = 0
			child.Transparency = 0.75
			child.Color = Theme.Green
			child.Material = Enum.Material.Neon
		elseif child:IsA("BasePart") and child.Name:match("^Gate%d+$") then
			child.Transparency = 1
		end
	end
end

function SpeedFX.start(_self: any)
	if player.Character then
		task.spawn(addTrail, player.Character)
	end
	player.CharacterAdded:Connect(addTrail)
	player:GetAttributeChangedSignal("NextGate"):Connect(highlightGate)

	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not camera or not humanoid or not root or not root:IsA("BasePart") then
			return
		end
		local velocity =
			Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
		local targetFov = BASE_FOV + math.clamp((velocity - 16) / 44, 0, 1) * 18
		camera.FieldOfView += (targetFov - camera.FieldOfView) * 0.1
		local trail = root:FindFirstChild("SpeedTrail")
		if trail and trail:IsA("Trail") then
			trail.Enabled = velocity > 30
		end
	end)
end

return SpeedFX
