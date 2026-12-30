--!strict
-- Trembling of the camera. One pool of trauma that always runs out, and nothing
-- at all for players who turned it off.
local RunService = game:GetService("RunService")

local Store = require(script.Parent.Store)

local Shake = {}
local trauma, floor = 0, 0

function Shake.add(amount: number)
	trauma = math.min(1, trauma + amount)
end

-- A tremble that lasts until it is set to 0 again.
function Shake.hold(amount: number)
	floor = amount
end

function Shake.start()
	RunService:BindToRenderStep("Shake", Enum.RenderPriority.Camera.Value + 1, function(dt)
		trauma = math.max(0, trauma - dt * 1.4)
		local profile = Store.profile
		local power = math.max(trauma * trauma, floor)
		local camera = workspace.CurrentCamera
		if power < 0.002 or not profile or not profile.settings.shake or not camera then
			return
		end
		local t = os.clock() * 11
		local function sway(salt: number): number
			return math.noise(t, salt, 0.5) * power
		end
		camera.CFrame *= CFrame.new(sway(1) * 1.2, sway(2) * 1.2, 0) * CFrame.Angles(
			sway(3) * 0.05,
			sway(4) * 0.05,
			sway(5) * 0.07
		)
	end)
end

return Shake
