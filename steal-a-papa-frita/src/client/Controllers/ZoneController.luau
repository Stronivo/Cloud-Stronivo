--!strict
-- Per-world atmosphere: tweens Lighting and switches music when you move between
-- the hub and the world islands.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local Worlds = require(Shared:WaitForChild("Config"):WaitForChild("Worlds"))
local SoundController = require(script.Parent.SoundController)

local ZoneController = {
	current = "City",
	overrideSky = false, -- EventController takes over the sky during Viernes
}

local MUSIC: { [string]: string } =
	{ City = "Hub", Desert = "Desert", Frozen = "Frozen", Volcano = "Volcano", Space = "Space" }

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
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		TweenService:Create(atmosphere, info, { Color = def.fogColor }):Play()
	end
	SoundController.music(MUSIC[worldId] or "Hub")
end

function ZoneController.start(_self: any)
	local player = Players.LocalPlayer
	ZoneController.apply("City")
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
