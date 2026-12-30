--!strict
-- The scene behind the main menu: a ledge high over the island with the
-- player's own person on it. Built on this client only; the server streams the
-- land around WorldDef.Vista while the menu is up.
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Figure = require(Shared.Figure)
local LobbyDef = require(Shared.LobbyDef)
local ModelBuilder = require(Shared.ModelBuilder)
local Models = require(Shared.Models)
local WorldDef = require(Shared.WorldDef)

local Stage = { progress = 0 } -- how much of the view has come in
local STILL = 4 -- the view is in when this many seconds bring nothing new to draw
-- The menu looks at the Waiting Yard, or at the island where there is no yard.
local YARD = workspace:GetAttribute("Place") == "lobby"
local HEART = Vector3.new(LobbyDef.Centre[1], LobbyDef.Centre[2], LobbyDef.Centre[3])
local EYE = if YARD
	then HEART + Vector3.new(-46, 27, 124)
	else Vector3.new(WorldDef.Vista[1], WorldDef.Vista[2], WorldDef.Vista[3])
local VIEW = CFrame.lookAt(EYE, if YARD then HEART + Vector3.new(34, 6, 0) else Vector3.new(300, 170, -500))
local FLAT = CFrame.lookAlong(EYE, VIEW.LookVector * Vector3.new(1, 0, 1))
local STAND = (FLAT * CFrame.new(-2.6, -4.6, -11.5)).Position -- under the feet
local IDLE = "rbxassetid://507766388"

-- Where the camera sits and how the person turns, in the space of STAND
type Pose = { eye: Vector3, look: Vector3, fov: number, yaw: number, blur: number, light: number }
local POSES: { [string]: Pose } = {
	menu = {
		eye = Vector3.new(2.6, 5.0, 13.5),
		look = Vector3.new(2.6, 4.9, 0),
		fov = 50,
		yaw = -28,
		blur = 0,
		light = 0.5,
	},
	body = {
		eye = Vector3.new(2.2, 3.9, 11.4),
		look = Vector3.new(2.2, 3.5, 0),
		fov = 42,
		yaw = 168,
		blur = 0.32,
		light = 1.5,
	},
	face = {
		eye = Vector3.new(1.0, 5.75, 5.2),
		look = Vector3.new(1.0, 5.45, 0),
		fov = 36,
		yaw = 162,
		blur = 0.5,
		light = 1.2,
	},
}

local set: Model?
local rig: Model?
local pose = POSES.menu
local turned = 0 -- by the player, in the creator
local running: RBXScriptConnection?

-- name, place around STAND, turn, scale
local DRESSING = {
	{ "fern", -4.6, 1.2, 40, 0.55 },
	{ "fern", 3.4, -2.2, 200, 0.4 },
	{ "lanternbush", -5.4, -2.6, 0, 0.7 },
	{ "meadow", 1.6, 2.6, 80, 0.5 },
	{ "meadow", -1.8, -2.4, 10, 0.5 },
	{ "lampbud", 5.0, 0.8, 130, 0.45 },
}

local function build(): Model
	local model = Instance.new("Model")
	model.Name = "Vista"
	local rock = ModelBuilder.prop(
		"fallrock",
		Models.Props.fallrock,
		CFrame.new(STAND) * FLAT.Rotation * CFrame.Angles(0, 0.6, 0),
		1.9
	)
	rock.Parent = model
	model.Parent = workspace
	local only = RaycastParams.new()
	only.FilterType = Enum.RaycastFilterType.Include
	only.FilterDescendantsInstances = { rock }
	local function top(x: number, z: number): Vector3?
		local from = (CFrame.new(STAND) * FLAT.Rotation * CFrame.new(x, 40, z)).Position
		local hit = workspace:Raycast(from, Vector3.yAxis * -80, only)
		return hit and hit.Position
	end
	local under = top(0, 0)
	if under then
		rock:PivotTo(rock:GetPivot() + Vector3.yAxis * (STAND.Y - under.Y))
	end
	for _, item in DRESSING do
		local name = item[1] :: string
		local at = top(item[2] :: number, item[3] :: number)
		if at then
			local turn = CFrame.Angles(0, math.rad(item[4] :: number), 0)
			local prop = ModelBuilder.prop(
				name,
				Models.Props[name],
				CFrame.new(at - Vector3.yAxis * 0.15) * turn,
				item[5] :: number
			)
			prop.Parent = model
		end
	end
	return model
end

local function person(parent: Instance): Model
	local made =
		Players:CreateHumanoidModelFromDescriptionAsync(Figure.description(), Enum.HumanoidRigType.R15)
	made.Name = "You"
	local humanoid = made:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local root = made:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	made.Parent = parent
	local animator = humanoid:FindFirstChildOfClass("Animator")
	local idle = Instance.new("Animation")
	idle.AnimationId = IDLE
	pcall(function()
		local track = (animator :: Animator):LoadAnimation(idle)
		track.Looped = true
		track:Play(0)
	end)
	return made
end

-- The land that can be seen from the ledge: the volcano, the isles, the towns.
local SIGHTS = if YARD
	then { EYE, HEART }
	else {
		EYE,
		Vector3.new(330, 200, -470),
		Vector3.new(420, 200, -640),
		Vector3.new(120, 120, -260),
		Vector3.new(-180, 220, -420),
		Vector3.new(-420, 220, -300),
		Vector3.new(-60, 220, -760),
		Vector3.new(200, 80, 20),
	}

-- Whether the ground on the slopes of the volcano has arrived.
local function slopes(): boolean
	if YARD then
		return workspace:FindFirstChild("Lobby") ~= nil
	end
	for _, spot in { { 250, -470 }, { 330, -350 }, { 450, -500 }, { 550, -600 } } do
		local y = WorldDef.heightAt(spot[1], spot[2]) - 8
		local corner = Vector3.new(spot[1], y, spot[2])
		local cell = Region3.new(corner, corner + Vector3.one * 4):ExpandToGrid(4)
		if workspace.Terrain:ReadVoxels(cell, 4)[1][1][1] == Enum.Material.Air then
			return false
		end
	end
	return true
end

-- Yields until the view has come in from the server, or `limit` seconds.
function Stage.load(limit: number)
	local left, started = #SIGHTS, os.clock()
	for _, spot in SIGHTS do
		task.spawn(function()
			pcall(function()
				Players.LocalPlayer:RequestStreamAroundAsync(spot, limit)
			end)
			left -= 1
		end)
	end
	while (left > 0 or not slopes()) and os.clock() - started < limit do
		Stage.progress = 0.6 * (1 - left / #SIGHTS)
		task.wait(0.1)
	end
	if set then
		ContentProvider:PreloadAsync({ set })
	end
	-- ground and models that have arrived still take a while to be drawn
	local drawn, since = 0, os.clock()
	while os.clock() - since < STILL and os.clock() - started < limit do
		local count = Stats.SceneTriangleCount
		if math.abs(count - drawn) > drawn * 0.02 then -- either way: a resized window spikes
			drawn, since = count, os.clock()
		end
		Stage.progress = math.min(0.99, Stage.progress + 0.005)
		task.wait(0.1)
	end
	Stage.progress = 1
end

function Stage.open()
	local model = build()
	set = model
	local you = person(model)
	rig = you
	local root = you:FindFirstChild("HumanoidRootPart") :: BasePart
	local humanoid = you:FindFirstChildOfClass("Humanoid") :: Humanoid
	local height = humanoid.HipHeight + root.Size.Y / 2

	local lamp = Instance.new("Part")
	lamp.Name = "KeyLight"
	lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch = true, false, false, false
	lamp.Transparency, lamp.Size = 1, Vector3.one * 0.2
	local light = Instance.new("SpotLight")
	light.Face, light.Angle, light.Range = Enum.NormalId.Front, 70, 30
	light.Color, light.Shadows = Color3.fromRGB(255, 226, 190), false
	light.Parent = lamp
	lamp.Parent = model
	local blur = Instance.new("DepthOfFieldEffect")
	blur.Name = "VistaBlur"
	blur.NearIntensity, blur.InFocusRadius = 0, 7
	blur.Parent = Lighting
	model.Destroying:Once(function()
		blur:Destroy()
	end)

	local camera = workspace.CurrentCamera
	local base = CFrame.new(STAND) * FLAT.Rotation
	local eye, look, fov, yaw, soft, shine = pose.eye, pose.look, pose.fov, pose.yaw, pose.blur, pose.light
	running = RunService.PreRender:Connect(function(dt)
		local ease = 1 - math.exp(-dt * 3.2)
		eye, look = eye:Lerp(pose.eye, ease), look:Lerp(pose.look, ease)
		fov += (pose.fov - fov) * ease
		yaw += (pose.yaw + turned - yaw) * (1 - math.exp(-dt * 6))
		soft += (pose.blur - soft) * ease
		shine += (pose.light - shine) * ease
		local t = os.clock()
		local drift = Vector3.new(math.sin(t * 0.21) * 0.16, math.sin(t * 0.33) * 0.09, 0) * (eye.Z / 11.5)
		-- narrow screens step back so the person stays in the frame
		local size = camera.ViewportSize
		local wide = math.clamp(1.6 / math.max(size.X / math.max(size.Y, 1), 0.4), 1, 2)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = math.min(fov * wide, 90)
		camera.CFrame = CFrame.lookAt(base * (eye + drift), base * look)
		camera.Focus = CFrame.new(STAND)
		root.CFrame = base * CFrame.new(0, height, 0) * CFrame.Angles(0, math.rad(yaw), 0)
		lamp.CFrame = CFrame.lookAt(base * (eye + Vector3.new(-3.5, 2.5, 0)), base * Vector3.new(0, 3.6, 0))
		light.Brightness = shine
		blur.FarIntensity, blur.FocusDistance = soft, eye.Z
	end)
end

function Stage.pose(name: string)
	pose = POSES[name]
	if name == "menu" then
		turned = 0
	end
end

function Stage.turn(degrees: number)
	turned += degrees
end

function Stage.dress(look: any, weapons: { string }?)
	if rig then
		ModelBuilder.dress(rig, Figure.style(look), weapons)
	end
end

function Stage.close()
	if running then
		running:Disconnect()
	end
	if set then
		set:Destroy()
	end
	set, rig, running = nil, nil, nil
	local camera = workspace.CurrentCamera
	camera.FieldOfView = 70
	camera.CameraType = Enum.CameraType.Custom
end

return Stage
