--!strict
-- Per-zone atmosphere: tweens Lighting and switches music + ambience when you walk from one
-- zone of the road into the next.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local Worlds = require(Shared:WaitForChild("Config"):WaitForChild("Worlds"))
local SoundController = require(script.Parent.SoundController)

local ZoneController = {
	current = "Home",
	overrideSky = false, -- EventController takes over the sky during Viernes
}

-- Zone id -> music track in Config/Sounds (every zone has its own; Home uses "Hub").
local MUSIC: { [string]: string } = { Home = "Hub" }

function ZoneController.apply(worldId: string)
	local def = Worlds.get(worldId)
	if not def then
		return
	end
	local info = TweenInfo.new(1.5, Enum.EasingStyle.Sine)
	TweenService:Create(Lighting, info, {
		Ambient = def.ambient,
		FogColor = def.fogColor,
		FogEnd = def.fogEnd,
		ClockTime = def.clockTime,
	}):Play()
	local tint = Lighting:FindFirstChild("ZoneTint")
	if not tint then
		local created = Instance.new("ColorCorrectionEffect")
		created.Name = "ZoneTint"
		created.Parent = Lighting
		tint = created
	end
	TweenService:Create(tint :: ColorCorrectionEffect, info, { TintColor = def.tint }):Play()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		TweenService:Create(atmosphere, info, { Color = def.fogColor }):Play()
	end
	SoundController.music(MUSIC[worldId] or worldId)
	SoundController.ambient(worldId)
end

function ZoneController.start(_self: any)
	local player = Players.LocalPlayer
	ZoneController.apply("Home")
	task.spawn(function()
		while true do
			task.wait(0.5)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local world = Layout.worldAt(root.Position)
				if world and world ~= ZoneController.current then
					ZoneController.current = world
					if not ZoneController.overrideSky then
						ZoneController.apply(world)
					end
				end
			end
		end
	end)
end

return ZoneController
