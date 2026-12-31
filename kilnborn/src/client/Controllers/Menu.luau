--!strict
-- From joining to standing in the world: a painted view while things load, the
-- same view come alive as the main menu, the creator, then a fade into play.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Cover = require(script.Parent.Parent.UI.Cover)
local Creator = require(script.Parent.Parent.UI.Creator)
local Detail = require(script.Parent.Detail)
local Kit = require(script.Parent.Parent.UI.Kit)
local Net = require(script.Parent.Parent.Net)
local Options = require(script.Parent.Parent.UI.Options)
local Now = require(script.Parent.Parent.Now)
local Quality = require(script.Parent.Parent.Quality)
local Stage = require(script.Parent.Parent.Stage)
local Store = require(script.Parent.Parent.Store)
local Surfaces = require(script.Parent.Surfaces)
local Types = require(ReplicatedStorage:WaitForChild("Shared").Types)

local Menu = {}
local player = Players.LocalPlayer
local HUD = { "Vitals", "Tracker", "Toasts", "Pads" }
local YARD = { Toasts = true, Yard = true } -- nothing to fight or follow in the Waiting Yard
local SLOW = TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local QUICK = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function tween(object: Instance, info: TweenInfo, goal: { [string]: any })
	TweenService:Create(object, info, goal):Play()
end

function Menu.hud(on: boolean)
	for _, name in HUD do
		local gui = (player :: any).PlayerGui:FindFirstChild(name)
		if gui then
			gui.Enabled = on and (YARD[name] or not Now.inYard())
		end
	end
	local yard = (player :: any).PlayerGui:FindFirstChild("Yard")
	if yard then
		yard.Enabled = on and Now.inYard()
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

-- What is being waited for, and how far along everything is.
local function progress(): (number, string)
	local yard = workspace:GetAttribute("Place") == "lobby"
	local world = workspace:GetAttribute(if yard then "LobbyReady" else "WorldReady") == true
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets ~= nil and assets:GetAttribute(if yard then "Basics" else "Ready") == true
	local done = (if models then 0.2 else 0)
		+ (if world then 0.2 else 0)
		+ Surfaces.progress * 0.25
		+ (if Surfaces.ready then 0.05 else 0)
		+ Stage.progress * 0.3
	local doing = if not models
		then "Throwing the clay"
		elseif not world then (if yard then "Sweeping the yard" else "Raising the island")
		elseif not Surfaces.ready then "Mixing the glazes"
		else "Opening the kiln"
	return done, doing
end

-- On an island's own server there is no menu: only the way in.
local function arrive()
	Kit.setModal("menu", true)
	Menu.hud(false)
	local party = {}
	for _, other in Players:GetPlayers() do
		table.insert(party, other.DisplayName)
	end
	local cover = Cover.travel("To the island", party)
	while not (workspace:GetAttribute("WorldReady") and Surfaces.ready and Store.profile) do
		local done, doing = progress()
		cover.mend(done / 0.7 * 0.9)
		cover.say(doing)
		task.wait(0.1)
	end
	Net.fire("Enter")
	Menu.land(cover)
end

-- Lifts the cover once the player stands on the island and can see it.
function Menu.land(cover: Cover.Travel)
	cover.say("Stepping ashore")
	local character: Model?
	repeat
		task.wait(0.1)
		character = player.Character
	until character and character:GetAttribute("Dressed") and not Now.inYard()
	local since = os.clock()
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character :: any }
	repeat
		task.wait(0.2)
		local under = workspace:Raycast((character :: Model):GetPivot().Position, Vector3.yAxis * -40, params)
		local drawn = Detail.settled or not Quality.light
	until (under and drawn and os.clock() - since > 1.2) or os.clock() - since > 20
	cover.mend(1)
	Now.still = false
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = (character :: Model):FindFirstChildOfClass("Humanoid") :: Humanoid
	Menu.hud(true)
	Kit.setModal("menu", false)
	cover.close()
end

function Menu.start()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
	while not workspace:GetAttribute("Place") do
		task.wait()
	end
	if workspace:GetAttribute("Place") == "island" then
		arrive()
		return
	end
	Kit.setModal("menu", true)
	local back = Cover.screen("Backdrop", 40)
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
	local ink = Cover.screen("Ink", 90)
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
		Size = UDim2.fromOffset(Cover.Width, 0),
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
		Size = UDim2.fromOffset(Cover.Width, 92),
		Parent = column,
	})
	local mend = Cover.seam(column, 2)
	local line = Kit.text({
		LayoutOrder = 3,
		Text = Cover.tip(1),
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
		Menu.hud(true)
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
		while not (workspace:GetAttribute("LobbyReady") and Store.profile) do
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
		line.Text = Cover.tip(1 + math.floor((os.clock() - began) / Cover.TipTime))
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
	Menu.hud(false)
	night:Destroy()
	tween(painting, SLOW, { ImageTransparency = 1 })
	status:Destroy()
	line.Text = "An island of clay, a fire going out. Go alone, or as many as four."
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
