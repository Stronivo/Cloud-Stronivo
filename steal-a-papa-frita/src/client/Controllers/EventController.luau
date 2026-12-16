--!strict
-- Event visuals: announcement banner, countdown in the HUD, fries rain and a golden
-- sky for VIERNES, sparkle rain for GOLDEN RAIN, blue tint for SPEED RUSH.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Events = require(Shared:WaitForChild("Config"):WaitForChild("Events"))
local Format = require(Shared:WaitForChild("Format"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Components = require(script.Parent.Parent.UI.Components)
local Theme = require(script.Parent.Parent.UI.Theme)
local HudController = require(script.Parent.HudController)
local SoundController = require(script.Parent.SoundController)
local ZoneController = require(script.Parent.ZoneController)

local EventController = {}

local banner: Frame
local bannerTitle: TextLabel
local bannerText: TextLabel
local countdownTarget = 0
local countdownPrefix = ""
local rainToken = 0
local tint: ColorCorrectionEffect

local function showBanner(title: string, text: string, color: Color3)
	banner.BackgroundColor3 = color
	bannerTitle.Text = title
	bannerText.Text = text
	banner.Visible = true
	banner.Position = UDim2.fromScale(0.5, -0.2)
	TweenService:Create(banner, Theme.Bouncy, { Position = UDim2.fromScale(0.5, 0.13) }):Play()
	task.delay(5, function()
		TweenService:Create(banner, Theme.Smooth, { Position = UDim2.fromScale(0.5, -0.2) }):Play()
	end)
end

local function rain(kind: "fries" | "gold", duration: number)
	rainToken += 1
	local token = rainToken
	local folder = Instance.new("Folder")
	folder.Name = "EventRain"
	folder.Parent = workspace
	local endsAt = os.clock() + duration
	task.spawn(function()
		while rainToken == token and os.clock() < endsAt do
			local camera = workspace.CurrentCamera
			if camera then
				for _ = 1, 4 do
					local p = Instance.new("Part")
					p.Anchored = false
					p.CanCollide = false
					p.CanQuery = false
					p.CanTouch = false
					p.Massless = true
					if kind == "fries" then
						p.Size = Vector3.new(0.4, 2.4, 0.4)
						p.Color = Color3.fromRGB(255, 200, 40)
					else
						p.Shape = Enum.PartType.Ball
						p.Size = Vector3.new(0.8, 0.8, 0.8)
						p.Color = Color3.fromRGB(255, 215, 60)
						p.Material = Enum.Material.Neon
					end
					local origin = camera.CFrame.Position
					p.CFrame = CFrame.new(
						origin + Vector3.new(math.random(-60, 60), 45, math.random(-60, 60))
					) * CFrame.Angles(math.random() * 3, math.random() * 3, math.random() * 3)
					p.Parent = folder
					p.AssemblyAngularVelocity = Vector3.new(math.random() * 6, 0, math.random() * 6)
					task.delay(4, function()
						p:Destroy()
					end)
				end
			end
			task.wait(0.15)
		end
		task.wait(4)
		folder:Destroy()
	end)
end

local function onAnnounce(payload: { [string]: any })
	local def = Events.get(payload.id)
	if not def then
		return
	end
	if payload.phase == "soon" then
		countdownTarget = payload.startsAt
		countdownPrefix = def.title .. " in "
		showBanner("GET READY!", def.title .. " starts in 30 seconds", def.color)
	elseif payload.phase == "start" then
		countdownTarget = payload.endsAt
		countdownPrefix = def.title .. " — "
		showBanner(def.title, def.description, def.color)
		SoundController.play("SecretSpawn")
		if def.id == "Viernes" then
			SoundController.music("Viernes")
			ZoneController.overrideSky = true
			TweenService:Create(Lighting, TweenInfo.new(2), {
				ClockTime = 17.6,
				Ambient = Color3.fromRGB(255, 170, 90),
			}):Play()
			rain("fries", payload.duration)
		elseif def.id == "GoldenRain" then
			rain("gold", payload.duration)
		elseif def.id == "SpeedRush" then
			TweenService
				:Create(tint, TweenInfo.new(1), { TintColor = Color3.fromRGB(200, 225, 255) })
				:Play()
		end
	elseif payload.phase == "end" then
		countdownTarget = 0
		rainToken += 1
		TweenService:Create(tint, TweenInfo.new(1), { TintColor = Color3.new(1, 1, 1) }):Play()
		if ZoneController.overrideSky then
			ZoneController.overrideSky = false
			ZoneController.apply(ZoneController.current)
		end
	end
end

function EventController.init(_self: any)
	local gui = Components.screen()
	banner = Instance.new("Frame")
	banner.Name = "EventBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Size = UDim2.fromScale(0.5, 0.13)
	banner.Position = UDim2.fromScale(0.5, -0.2)
	banner.Visible = false
	banner.ZIndex = 35
	Components.corner(banner, UDim.new(0, 18))
	Components.sheen(banner, 0.2)
	Components.stroke(banner, Theme.White, 2, 0.3)
	bannerTitle = Components.text({
		text = "",
		size = UDim2.fromScale(0.94, 0.55),
		position = UDim2.fromScale(0.03, 0.05),
		strokeColor = Theme.Brown,
		maxTextSize = 48,
		parent = banner,
	})
	bannerText = Components.text({
		text = "",
		size = UDim2.fromScale(0.94, 0.33),
		position = UDim2.fromScale(0.03, 0.62),
		color = Theme.Brown,
		font = Theme.BodyFont,
		maxTextSize = 26,
		parent = banner,
	})
	banner.Parent = gui

	tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "EventTint"
	tint.Parent = Lighting
end

function EventController.start(_self: any)
	Remotes.event("EventAnnounce").OnClientEvent:Connect(onAnnounce)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local label = HudController.eventLabel
			if label then
				local remaining = countdownTarget - workspace:GetServerTimeNow()
				label.Text = if countdownTarget > 0 and remaining > 0
					then countdownPrefix .. Format.time(remaining)
					else ""
			end
		end
	end)
end

return EventController
