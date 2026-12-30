--!strict
-- The island map. The picture is painted from the same height field the island
-- is made of (blender/chart.py), so a place in the world has an exact place on it.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Journal = require(Shared.Util.Journal)
local WorldDef = require(Shared.WorldDef)
local Kit = require(script.Parent.Parent.UI.Kit)
local Now = require(script.Parent.Parent.Now)
local Options = require(script.Parent.Parent.UI.Options)
local Sound = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)
local Surfaces = require(script.Parent.Surfaces)

local Chart = {}
local SPAN, TOP, BOTTOM, TILT = 1000, -985, 815, math.rad(36) -- as in blender/chart.py
local ACROSS, DOWN = math.cos(TILT), math.sin(TILT)
local WIDE, TALL = 680, 612
local CLOSER = 2.4
local HALO = Color3.fromRGB(252, 246, 232)

-- Names stay clear of each other and of what they name.
local NUDGE: { [string]: { number } } = {
	firingfloor = { 0, -52 },
	kilnmouth = { 74, 0 },
	bellstack = { 0, 28 },
}
local TITLES: { [string]: { number } } = { -- x, z of each region's name
	paperwood = { -440, 215 },
	stacks = { -610, -330 },
	slagmarch = { 300, -210 },
	greatkiln = { 640, -760 },
	saltmirror = { 640, 560 },
}

local gui: ScreenGui, page: Frame, pop: UIScale, sheet: Frame, picture: ImageLabel
local you: Frame, goal: TextLabel
local place: TextLabel, line: TextLabel, sky: TextLabel, quest: TextLabel, zoomButton: TextButton
local names: { [string]: { TextLabel } } = {}
local others: { [Player]: Frame } = {}
local open, zoom = false, 1
local centre = Vector2.new(0.5, 0.5)

local function spot(x: number, y: number, z: number): UDim2
	local v = (z * ACROSS - math.max(y, 0) * DOWN - TOP) / (BOTTOM - TOP)
	return UDim2.fromScale((x + SPAN) / (2 * SPAN), v)
end

local function ground(x: number, z: number): UDim2
	return spot(x, WorldDef.heightAt(x, z), z)
end

local function hold()
	local half = 0.5 / zoom
	centre = Vector2.new(math.clamp(centre.X, half, 1 - half), math.clamp(centre.Y, half, 1 - half))
	sheet.Size = UDim2.fromScale(zoom, zoom)
	sheet.Position = UDim2.fromScale(0.5 - centre.X * zoom, 0.5 - centre.Y * zoom)
	zoomButton.Text = if zoom > 1 then "Whole island" else "Closer"
end

local function mine(): BasePart?
	local character = Players.LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function setZoom(to: number)
	zoom = to
	local root = mine()
	if to > 1 and root then
		local at = spot(root.Position.X, root.Position.Y, root.Position.Z)
		centre = Vector2.new(at.X.Scale, at.Y.Scale)
	end
	hold()
end

local function label(text: string, size: number, font: Font, at: UDim2, order: number): TextLabel
	return Kit.text({
		Text = text,
		FontFace = font,
		TextSize = size,
		TextWrapped = false,
		AutomaticSize = Enum.AutomaticSize.XY,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = at,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = order,
		Parent = sheet,
	})
end

local function halo(text: TextLabel, thick: number)
	Kit.make("UIStroke", { Color = HALO, Thickness = thick, Transparency = 0.12, Parent = text })
end

local function draw()
	for _, region in WorldDef.Regions do
		local at = TITLES[region.id]
		local title = label(region.name, 27, Kit.Title, ground(at[1], at[2]), 6)
		halo(title, 2.4)
		names[region.id] = { title }
	end
	for _, site in WorldDef.Sites do
		local at = spot(site.x, site.h, site.z)
		local nudge = NUDGE[site.id] or { 0, 24 }
		local dot = Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at,
			Size = UDim2.fromOffset(9, 9),
			Rotation = 45,
			BackgroundColor3 = Kit.Rust,
			BorderSizePixel = 0,
			ZIndex = 4,
			Parent = sheet,
		}, { Kit.make("UIStroke", { Color = HALO, Thickness = 1.5 }) })
		local name = label(
			site.name,
			13,
			Kit.Strong,
			at + UDim2.fromOffset(nudge[1], nudge[2]) - UDim2.fromOffset(0, 8),
			5
		)
		halo(name, 1.6)
		name:GetPropertyChangedSignal("Visible"):Connect(function()
			dot.Visible = name.Visible
		end)
		table.insert(names[site.region], name)
	end
end

local function hourName(): string
	local h = Now.hour
	local when = if h < 5.2 or h >= 20
		then "Night"
		elseif h < 7 then "Dawn"
		elseif h < 11 then "Morning"
		elseif h < 14 then "Midday"
		elseif h < 17 then "Afternoon"
		else "Dusk"
	local w = Now.weather
	local how = if Now.eruption > 0
		then "the Kiln is erupting"
		elseif w.storm > 0.4 then "a thunderstorm"
		elseif w.rain > 0.3 then "rain"
		elseif w.mist > 0.5 then "thick mist"
		elseif w.cloud > 0.7 then "clouds"
		else "a clear sky"
	return `{when}, {how}`
end

local function refresh()
	local profile = Store.profile
	local root = mine()
	if not profile or not open then
		return
	end
	for _, region in WorldDef.Regions do
		local known = profile.regions[region.id] == true
		for i, text in names[region.id] do
			if i == 1 then
				text.Text = if known then region.name else "Not yet walked"
				text.TextTransparency = if known then 0 else 0.35
				text.TextSize = if known then 27 else 19
			else
				text.Visible = known
			end
		end
	end
	local guide = Journal.guide(profile)
	goal.Visible = guide ~= nil and guide.x ~= nil
	if guide then
		quest.Text = `{guide.title}\n{guide.text}`
		if guide.x and guide.z then
			goal.Position = ground(guide.x, guide.z)
		end
	else
		quest.Text = "No errand just now. Look for people with a mark over their heads."
	end
	you.Visible = root ~= nil
	if root then
		local p, look = root.Position, root.CFrame.LookVector
		you.Position = spot(p.X, p.Y, p.Z)
		you.Rotation = math.deg(math.atan2(look.X, -look.Z * ACROSS))
		local region = WorldDef.regionAt(p.X, p.Z)
		for _, each in WorldDef.Regions do
			if each.id == region then
				place.Text, line.Text = each.name, each.tagline .. "."
			end
		end
	end
	sky.Text = hourName()
	for _, player in Players:GetPlayers() do
		if player ~= Players.LocalPlayer and not others[player] then
			others[player] = Kit.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(10, 10),
				BackgroundColor3 = Color3.fromRGB(52, 122, 134),
				ZIndex = 7,
				Parent = sheet,
			}, { Kit.round(5), Kit.make("UIStroke", { Color = HALO, Thickness = 2 }) })
		end
	end
	for player, dot in others do
		local character = player.Character
		if player.Parent ~= Players then
			dot:Destroy()
			others[player] = nil
		else
			dot.Visible = character ~= nil and character:FindFirstChild("HumanoidRootPart") ~= nil
			if dot.Visible and character then
				local p = character:GetPivot().Position
				dot.Position = spot(p.X, p.Y, p.Z)
			end
		end
	end
end

-- The page never grows past a small screen.
local opening: Tween? = nil
local function settle()
	if opening then
		opening:Cancel()
	end
	local room, size = (page.Parent :: Frame).Size, page.Size
	local whole = math.min(1, (room.X.Offset - 16) / size.X.Offset, (room.Y.Offset - 12) / size.Y.Offset)
	pop.Scale = whole * 0.94
	local tween = TweenService:Create(pop, Kit.Open, { Scale = whole })
	opening = tween
	tween:Play()
end

function Chart.close()
	if not open then
		return
	end
	open = false
	gui.Enabled = false
	Kit.setModal("Chart", false)
	Kit.focus(nil)
	ContextActionService:UnbindAction("CloseChart")
end

function Chart.toggle()
	if open then
		Chart.close()
		return
	elseif Kit.isModal() or Now.inYard() then
		return
	end
	open = true
	gui.Enabled = true
	Kit.setModal("Chart", true)
	setZoom(1)
	refresh()
	settle()
	Sound.play("page", { volume = 0.8, ui = true })
	Kit.focus(zoomButton)
	ContextActionService:BindActionAtPriority("CloseChart", function(_, state)
		if state == Enum.UserInputState.Begin then
			Chart.close()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.X, Enum.KeyCode.ButtonB)
end

local function build()
	local root: Frame
	gui, root = Kit.screen("Chart", 21)
	gui.Enabled = false
	pop = Kit.make("UIScale", {})
	page = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDE + 300, TALL + 24),
		BackgroundColor3 = Kit.Paper,
		Active = true,
		Parent = root,
	}, { Kit.round(8), pop, Kit.make("UIStroke", { Color = Kit.Line, Thickness = 1 }) })
	local window = Kit.make("Frame", {
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(WIDE, TALL),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Active = true,
		Parent = page,
	})
	sheet = Kit.make("Frame", { BackgroundTransparency = 1, Parent = window })
	picture = Kit.make("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ImageTransparency = 1,
		Parent = sheet,
	})
	you = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(26, 26),
		BackgroundTransparency = 1,
		ZIndex = 9,
		Parent = sheet,
	})
	for i, thick in { 21, 15 } do -- an arrowhead: a pale one under an inked one
		for _, side in { -1, 1 } do
			Kit.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, side * 4.2, 0.5, 0),
				Size = UDim2.fromOffset(thick * 0.42, thick * 1.15),
				Rotation = side * -24,
				BackgroundColor3 = if i == 1 then HALO else Kit.Ink,
				BorderSizePixel = 0,
				ZIndex = 8 + i,
				Parent = you,
			}, { Kit.round(3) })
		end
	end
	goal = Kit.text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(34, 34),
		Text = "◆",
		TextSize = 28,
		TextColor3 = Kit.Gold,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 8,
		Parent = sheet,
	})
	Kit.make("UIStroke", { Color = Kit.Ink, Thickness = 2, Parent = goal })
	TweenService:Create(
		goal,
		TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ TextSize = 36 }
	):Play()

	local side = Kit.make("Frame", {
		Position = UDim2.fromOffset(WIDE + 32, 26),
		Size = UDim2.new(0, 248, 1, -46),
		BackgroundTransparency = 1,
		Parent = page,
	})
	local column = Kit.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = side,
	}, { Kit.list(6) })
	local function say(order: number, props: { [string]: any }): TextLabel
		props.LayoutOrder = order
		props.Size = UDim2.new(1, 0, 0, 0)
		props.AutomaticSize = Enum.AutomaticSize.Y
		props.Parent = column
		return Kit.text(props)
	end
	place = say(1, { FontFace = Kit.Title, TextSize = 34, Text = "" })
	line = say(2, { TextSize = 15, TextColor3 = Kit.Soft, Text = "" })
	sky = say(3, { TextSize = 15, Text = "" })
	Kit.make("Frame", {
		LayoutOrder = 4,
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Kit.Line,
		BorderSizePixel = 0,
		Parent = column,
	})
	say(5, { TextSize = 14, FontFace = Kit.Strong, TextColor3 = Kit.Rust, Text = "Where to" })
	quest = say(6, { TextSize = 15, LineHeight = 1.2, Text = "" })
	local buttons = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 142),
		BackgroundTransparency = 1,
		Parent = side,
	}, { Kit.list(8) })
	local size = UDim2.new(1, 0, 0, 42)
	zoomButton = Kit.button("Closer", { order = 1, size = size, primary = true }, function()
		setZoom(if zoom > 1 then 1 else CLOSER)
	end)
	zoomButton.Parent = buttons
	Kit.button("Settings", { order = 2, size = size }, function()
		Chart.close()
		Options.open()
	end).Parent =
		buttons
	Kit.button("Close", { order = 3, size = size }, Chart.close).Parent = buttons
	draw()
	hold()

	-- drag to look around, wheel to come closer
	local finger: InputObject? = nil
	local from, start = Vector3.zero, centre
	window.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			finger, from, start = input, input.Position, centre
		end
	end)
	window.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			setZoom(if input.Position.Z > 0 then CLOSER else 1)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if finger and (input == finger or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local moved = input.Position - from
			centre = start - Vector2.new(moved.X, moved.Y) / sheet.AbsoluteSize
			hold()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == finger then
			finger = nil
		end
	end)
	root:GetPropertyChangedSignal("Size"):Connect(function()
		if open then
			settle() -- a hidden screen only learns its real size once it is shown
		end
	end)
end

function Chart.start()
	build()
	ContextActionService:BindAction("OpenChart", function(_, state)
		if state == Enum.UserInputState.Begin then
			Chart.toggle()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.M, Enum.KeyCode.ButtonY)
	task.spawn(function()
		while not Surfaces.ready do
			task.wait(0.5)
		end
		if Surfaces.pictures.chart then
			picture.ImageContent = Surfaces.pictures.chart
			picture.ImageTransparency = 0
		end
	end)
	while true do
		task.wait(0.2)
		refresh()
	end
end

return Chart
