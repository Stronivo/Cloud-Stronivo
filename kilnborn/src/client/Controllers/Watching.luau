--!strict
-- The field book fills by looking. Keep an animal near the middle of the view
-- for a moment and, if it is doing something new, the server writes it down.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Defs = require(Shared.Creatures)
local Fieldbook = require(Shared.Util.Fieldbook)
local Kit = require(script.Parent.Parent.UI.Kit)
local Net = require(script.Parent.Parent.Net)
local Now = require(script.Parent.Parent.Now)
local Store = require(script.Parent.Parent.Store)

local Watching = {}
local TICK, NEEDED = 0.15, 1.5
local REACH, CONE = 80, math.cos(math.rad(11))
local EASE = TweenInfo.new(TICK, Enum.EasingStyle.Linear)

local function clear(eye: Vector3, at: Vector3, params: RaycastParams): boolean
	local gap = at - eye
	local hit = workspace:Raycast(eye, gap * 0.94, params)
	return hit == nil
end

function Watching.start()
	local _, root = Kit.screen("Watching", 4)
	local card = Kit.make("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.6),
		Size = UDim2.fromOffset(200, 34),
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Parent = root,
	})
	local label = Kit.text({
		Size = UDim2.new(1, 0, 0, 22),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Color3.fromRGB(250, 240, 222),
		TextStrokeTransparency = 0.5,
		TextSize = 15,
		Parent = card,
	})
	local track = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 25),
		Size = UDim2.fromOffset(120, 4),
		BackgroundColor3 = Kit.Ink,
		BackgroundTransparency = 0.4,
		Parent = card,
	}, { Kit.round(2) })
	local fill = Kit.make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Kit.Gold,
		Parent = track,
	}, { Kit.round(2) })

	local folder = workspace:WaitForChild("Creatures")
	local params = RaycastParams.new()
	params.IgnoreWater = true
	local held, about, since = nil :: Instance?, "", 0
	while true do
		task.wait(TICK)
		local camera, profile = workspace.CurrentCamera, Store.profile
		local best, sight, bestDot = nil :: BasePart?, "", CONE
		if camera and profile and not Now.still and not Kit.isModal() then
			local eye, look = camera.CFrame.Position, camera.CFrame.LookVector
			params.FilterDescendantsInstances = { Players.LocalPlayer.Character :: any }
			for _, animal in folder:GetChildren() do
				local kind = animal:GetAttribute("Kind")
				if not animal:IsA("BasePart") or type(kind) ~= "string" then
					continue
				end
				local gap = animal.Position - eye
				-- big ones are easier to keep in view
				local dot = gap.Unit:Dot(look) + Defs[kind].radius / math.max(gap.Magnitude, 1) * 0.12
				if gap.Magnitude > REACH or dot < bestDot then
					continue
				end
				local shown = Fieldbook.sight(animal:GetAttribute("State") or "", Now.night > 0.5)
				local seen = profile.lore[kind]
				if shown and not (seen and seen[shown]) and Fieldbook.rank(profile, kind) < 3 then
					if clear(eye, animal.Position + Vector3.yAxis, params) then
						best, sight, bestDot = animal, shown, dot
					end
				end
			end
		end
		if best ~= held or sight ~= about then
			held, about, since = best, sight, 0
			fill.Size = UDim2.fromScale(0, 1)
		end
		TweenService:Create(card, EASE, { GroupTransparency = if best then 0 else 1 }):Play()
		if best then
			local kind = best:GetAttribute("Kind") :: string
			local known = profile and profile.lore[kind]
			label.Text = if known then "Watching the " .. Defs[kind].name else "Something new"
			since += TICK
			TweenService:Create(fill, EASE, { Size = UDim2.fromScale(math.min(1, since / NEEDED), 1) }):Play()
			if since >= NEEDED then
				since = -1.5 -- time for the answer to come back
				Net.fire("Watch", best)
			end
		end
	end
end

return Watching
