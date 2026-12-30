--!strict
-- From joining to standing in the world: a painted view while things load, the
-- same view come alive as the main menu, the creator, then a fade into play.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Creator = require(script.Parent.Parent.UI.Creator)
local Kit = require(script.Parent.Parent.UI.Kit)
local Net = require(script.Parent.Parent.Net)
local Options = require(script.Parent.Parent.UI.Options)
local Now = require(script.Parent.Parent.Now)
local Stage = require(script.Parent.Parent.Stage)
local Store = require(script.Parent.Parent.Store)
local Surfaces = require(script.Parent.Surfaces)
local Types = require(ReplicatedStorage:WaitForChild("Shared").Types)

local Menu = {}
local player = Players.LocalPlayer
local HUD = { "Vitals", "Tracker", "Toasts", "Pads" }
local SLOW = TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local QUICK = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local WIDTH, LINKS = 430, 30 -- the seam under the title
local TIP_TIME = 6

type Keys = { key: string, pad: string, touch: string }
local TIPS: { { say: string, keys: Keys? } } = {
	{ say = "A crack is not an end. Here it is mended in gold, and shown." },
	{ say = "%s slips you out from under a heavy blow.", keys = { key = "Q", pad = "B", touch = "Dodge" } },
	{ say = "The Great Kiln has burned for longer than anyone can count. It is going out." },
	{ say = "%s draws the bow.", keys = { key = "R", pad = "L2", touch = "Bow" } },
	{ say = "Water shines at the edge of the Paperwood. Rivers cut every land from the next." },
	{ say = "%s opens your journal.", keys = { key = "J", pad = "D-pad left", touch = "Journal" } },
}

local function tween(object: Instance, info: TweenInfo, goal: { [string]: any })
	TweenService:Create(object, info, goal):Play()
end

local function setHud(on: boolean)
	for _, name in HUD do
		local gui = (player :: any).PlayerGui:FindFirstChild(name)
		if gui then
			gui.Enabled = on
		end
	end
	GuiService.TouchControlsEnabled = on
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, on)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		-- it opens over the Pack and Journal buttons and swallows the first tap
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	end)
end

local function cover(name: string, order: number): ScreenGui
	return Kit.make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = order,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
end

-- A jagged gold line that mends from left to right. Returns its progress setter.
local function seam(parent: Instance, order: number): (number) -> ()
	local holder = Kit.make("Frame", {
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(WIDTH, 30),
		Parent = parent,
	})
	local dice = Random.new(11)
	local links: { Frame } = {}
	local function line(a: Vector2, b: Vector2, thick: number): Frame
		local way = b - a
		return Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
			Size = UDim2.fromOffset(way.Magnitude + thick * 0.6, thick),
			Rotation = math.deg(math.atan2(way.Y, way.X)),
			BackgroundColor3 = Kit.Gold,
			BorderSizePixel = 0,
			BackgroundTransparency = 0.82,
			Parent = holder,
		})
	end
	local from = Vector2.new(0, 15)
	for i = 1, LINKS do
		local to = Vector2.new(i / LINKS * WIDTH, 15 + dice:NextNumber(-7, 7))
		local main = line(from, to, 3)
		links[i] = main
		if i % 6 == 3 then
			local twig =
				line(to, to + Vector2.new(dice:NextNumber(5, 12), dice:NextNumber(9, 13) * (-1) ^ i), 2)
			main:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
				twig.BackgroundTransparency = main.BackgroundTransparency
			end)
		end
		from = to
	end
	local shown = 0
	return function(progress: number)
		local upTo = math.floor(progress * LINKS + 0.01)
		for i = shown + 1, upTo do
			tween(links[i], QUICK, { BackgroundTransparency = 0 })
		end
		shown = math.max(shown, upTo)
	end
end

local function tip(index: number): string
	local entry = TIPS[(index - 1) % #TIPS + 1]
	if not entry.keys then
		return entry.say
	end
	local using = UserInputService.PreferredInput
	local label = if using == Enum.PreferredInput.Touch
		then entry.keys.touch
		elseif using == Enum.PreferredInput.Gamepad then entry.keys.pad
		else entry.keys.key
	return string.format(entry.say, label)
end

-- What is being waited for, and how far along everything is.
local function progress(): (number, string)
	local world = workspace:GetAttribute("WorldReady") == true
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets ~= nil and assets:GetAttribute("Ready") == true
	local done = (if models then 0.2 else 0)
		+ (if world then 0.2 else 0)
		+ Surfaces.progress * 0.25
		+ (if Surfaces.ready then 0.05 else 0)
		+ Stage.progress * 0.3
	local doing = if not models
		then "Throwing the clay"
		elseif not world then "Raising the island"
		elseif not Surfaces.ready then "Mixing the glazes"
		else "Opening the kiln"
	return done, doing
end

function Menu.start()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
	Kit.setModal("menu", true)
	local back = cover("Backdrop", 40)
	local night = Kit.make("Frame", { -- behind the painting, until it is unpacked
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(196, 214, 212),
		BorderSizePixel = 0,
		Parent = back,
	})
	local mist = Kit.make("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.62, 1),
		BackgroundColor3 = Kit.Paper,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = back,
	}, {
		Kit.make("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.55, 0.35),
				NumberSequenceKeypoint.new(1, 0.12),
			}),
		}),
	})
	local ink = cover("Ink", 90)
	local shade = Kit.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Kit.Ink,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = ink,
	})

	local gui, root = Kit.screen("Menu", 50)
	local column = Kit.make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -56, 0.5, 0),
		Size = UDim2.fromOffset(WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = root,
	}, { Kit.list(6) })
	Kit.text({
		LayoutOrder = 1,
		Text = "KILNBORN",
		FontFace = Kit.Title,
		TextSize = 98,
		TextWrapped = false,
		Size = UDim2.fromOffset(WIDTH, 92),
		Parent = column,
	})
	local mend = seam(column, 2)
	local line = Kit.text({
		LayoutOrder = 3,
		Text = tip(1),
		TextSize = 17,
		Size = UDim2.new(1, 0, 0, 56),
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = column,
	})
	local status = Kit.text({
		LayoutOrder = 4,
		Text = "",
		TextSize = 14,
		TextColor3 = Kit.Soft,
		Size = UDim2.new(1, 0, 0, 20),
		Parent = column,
	})

	local painting: ImageLabel = Kit.make("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ImageTransparency = 1,
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 2,
		Parent = back,
	})
	task.spawn(function()
		painting.ImageContent = Surfaces.paint("vista")
		tween(painting, QUICK, { ImageTransparency = 0 })
	end)

	-- the player may already be in the world when this client is only a test's
	local entered = false
	local menuUp: Frame?
	local function enter(character: Model)
		while not character:GetAttribute("Dressed") do
			if character.Parent == nil then
				return
			end
			task.wait(0.1)
		end
		if entered then
			return
		end
		entered = true
		tween(shade, QUICK, { BackgroundTransparency = 0 })
		task.wait(0.4)
		gui:Destroy()
		back:Destroy()
		Stage.close()
		Now.still = false
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local camera = workspace.CurrentCamera
			camera.CameraSubject = humanoid
		end
		setHud(true)
		Kit.setModal("menu", false)
		task.wait(0.3)
		tween(shade, SLOW, { BackgroundTransparency = 1 })
		task.wait(1)
		ink:Destroy()
	end
	player.CharacterAdded:Connect(enter)
	if player.Character then
		task.spawn(enter, player.Character)
	end

	local seen = false
	task.spawn(function()
		while not (workspace:GetAttribute("WorldReady") and Store.profile) do
			task.wait(0.1)
		end
		if entered then
			return
		end
		-- the camera stands on the ledge early, so what it sees comes first
		Stage.open()
		local mine = (Store.profile :: any) :: Types.Profile
		Stage.dress(mine.look, { mine.equipped.weapon, mine.equipped.bow })
		Stage.load(25)
		seen = true
	end)
	local began = os.clock()
	while true do
		local done, doing = progress()
		mend(done)
		status.Text = doing
		line.Text = tip(1 + math.floor((os.clock() - began) / TIP_TIME))
		if entered or (seen and Surfaces.ready) then
			break
		end
		task.wait(0.1)
	end
	if entered then
		while not seen and Stage.progress > 0 do
			task.wait(0.1)
		end
		Stage.close()
		return
	end
	local profile = assert(Store.profile, "no profile")
	local look = profile.look
	local arms = { profile.equipped.weapon, profile.equipped.bow }
	mend(1)
	setHud(false)
	night:Destroy()
	tween(painting, SLOW, { ImageTransparency = 1 })
	status:Destroy()
	line.Text = "An island of clay, a fire going out."
	line.Size = UDim2.new(1, 0, 0, 44)

	local function play()
		tween(shade, QUICK, { BackgroundTransparency = 0 })
		Net.fire("Enter")
	end
	local showMenu: () -> ()
	local function create(first: boolean)
		if menuUp then
			menuUp:Destroy()
			menuUp = nil
		end
		column.Visible, mist.Visible = false, false
		Creator.open(root, look, if first then "Begin" else "Keep", function(result)
			column.Visible, mist.Visible = true, true
			if result then
				look = result
				Net.fire("SetLook", result)
			end
			Stage.dress(look, arms)
			Stage.pose("menu")
			if result and first then
				play()
			else
				showMenu()
			end
		end)
	end
	function showMenu()
		local created = (Store.profile or profile).created
		local buttons = Kit.make("Frame", {
			LayoutOrder = 5,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(260, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = column,
		}, { Kit.list(10) })
		local wide = UDim2.fromOffset(260, 52)
		local pressed = false
		local start = Kit.button(
			if created then "Continue" else "Begin",
			{ order = 1, primary = true, size = wide },
			function()
				if pressed then
					return
				end
				pressed = true
				if created then
					play()
				else
					create(true)
				end
			end
		)
		start.Name = "Play"
		start.Parent = buttons
		if created then
			local shape = Kit.button("Shape your clay", { order = 2, size = wide }, function()
				if not pressed then
					create(false)
				end
			end)
			shape.Name = "Shape"
			shape.Parent = buttons
		end
		local options = Kit.button("Settings", { order = 3, size = wide }, function()
			if not pressed then
				Options.open()
			end
		end)
		options.Name = "Settings"
		options.Parent = buttons
		menuUp = buttons
		Kit.focus(start)
	end
	showMenu()
end

return Menu
