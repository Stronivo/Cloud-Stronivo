--!strict
-- The Waiting Yard as this player sees it: how full each square is, how long is
-- left, and the way over to the island.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Cover = require(script.Parent.Parent.UI.Cover)
local Kit = require(script.Parent.Parent.UI.Kit)
local Menu = require(script.Parent.Menu)
local Net = require(script.Parent.Parent.Net)
local Now = require(script.Parent.Parent.Now)
local Options = require(script.Parent.Parent.UI.Options)
local Sound = require(script.Parent.Parent.Sound)
local Surfaces = require(script.Parent.Surfaces)

local Yard = {}
local player = Players.LocalPlayer
local SEATS = Config.Lobby.Seats
local PALE = Color3.fromRGB(255, 240, 214)
local EASE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

type Sign = {
	model: Instance,
	seats: { Frame },
	count: TextLabel,
	clock: TextLabel,
	shown: number,
	beat: number,
}
local signs: { Sign } = {}

local function hang(model: Instance)
	local base = model:WaitForChild("Base", 20)
	if not base then
		return
	end
	local gui = Kit.make("BillboardGui", {
		Name = "SquareSign",
		Adornee = base,
		Size = UDim2.fromScale(15, 7.4),
		StudsOffsetWorldSpace = Vector3.new(0, 11.5, 0),
		MaxDistance = 170,
		LightInfluence = 0,
		AlwaysOnTop = false,
		ResetOnSpawn = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local function label(y: number, tall: number, font: Font): TextLabel
		return Kit.text({
			Position = UDim2.fromScale(0, y),
			Size = UDim2.fromScale(1, tall),
			FontFace = font,
			TextScaled = true,
			TextColor3 = PALE,
			TextStrokeColor3 = Kit.Ink,
			TextStrokeTransparency = 0.35,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "",
			Parent = gui,
		})
	end
	local count = label(0, 0.4, Kit.Title)
	local row = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 0.43),
		Size = UDim2.fromScale(1, 0.17),
		Parent = gui,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0.03, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local seats = {}
	for i = 1, SEATS do
		seats[i] = Kit.make("Frame", {
			LayoutOrder = i,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Kit.Ink,
			BackgroundTransparency = 0.35,
			Parent = row,
		}, {
			Kit.make("UIAspectRatioConstraint", { AspectRatio = 1 }),
			Kit.make("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Kit.make("UIStroke", { Color = Kit.Gold, Thickness = 2 }),
		})
	end
	table.insert(signs, {
		model = model,
		seats = seats,
		count = count,
		clock = label(0.64, 0.26, Kit.Strong),
		shown = -1,
		beat = -1,
	})
end

local function draw(sign: Sign)
	local count = sign.model:GetAttribute("Count") or 0
	local ends = sign.model:GetAttribute("Ends")
	if count ~= sign.shown then
		sign.shown = count
		for i, seat in sign.seats do
			local taken = i <= count
			TweenService:Create(seat, EASE, {
				BackgroundColor3 = if taken then Color3.fromRGB(255, 176, 74) else Kit.Ink,
				BackgroundTransparency = if taken then 0 else 0.35,
			}):Play()
		end
		local glow = sign.model:FindFirstChild("Glow")
		if glow then
			TweenService:Create(glow, EASE, { Transparency = 0.93 - 0.6 * count / SEATS }):Play()
		end
		sign.count.Text = `{count} / {SEATS}`
	end
	local left = if ends then math.max(0, math.ceil(ends - workspace:GetServerTimeNow())) else nil
	sign.clock.Text = if not left
		then "Step in"
		elseif left == 0 then "Off we go"
		elseif count >= SEATS then `Full. Leaving in {left}`
		else `Leaving in {left}`
	if left ~= sign.beat then
		sign.beat = left or -1
		if left and left <= 5 and player:GetAttribute("Seated") then
			Sound.play("click", { volume = 0.9, pitch = 0.8 + (5 - left) * 0.06, ui = true })
		end
	end
end

function Yard.start()
	if workspace:GetAttribute("Place") ~= "lobby" then
		return
	end
	local gui, root = Kit.screen("Yard", 5)
	gui.Enabled = false
	local card = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(470, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Kit.Paper,
		BackgroundTransparency = 0.08,
		Parent = root,
	}, { Kit.round(6), Kit.pad(18, 10), Kit.list(2) })
	local title = Kit.text({
		LayoutOrder = 1,
		FontFace = Kit.Title,
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 28),
		Text = "The Waiting Yard",
		Parent = card,
	})
	local note = Kit.text({
		LayoutOrder = 2,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 20),
		Parent = card,
	})
	local settings = Kit.button("Settings", { size = UDim2.fromOffset(122, 44) }, function()
		if not Kit.isModal() then
			Options.open()
		end
	end)
	settings.AnchorPoint = Vector2.new(1, 0)
	settings.Position = UDim2.new(1, -20, 0, 14)
	settings.Parent = root

	CollectionService:GetInstanceAddedSignal("WaitingSquare"):Connect(function(model)
		task.spawn(hang, model)
	end)
	for _, model in CollectionService:GetTagged("WaitingSquare") do
		task.spawn(hang, model)
	end

	local cover: Cover.Travel? = nil
	Net.on("Travel", function(trip: { names: { string } }?)
		if not trip then
			-- not after all
			if cover then
				cover.close()
				cover = nil
				Kit.setModal("travel", false)
				Menu.hud(true)
			end
			return
		end
		Kit.setModal("travel", true)
		Menu.hud(false)
		Sound.play("level", { volume = 0.7, ui = true })
		local made = Cover.travel("To the island", trip.names)
		cover = made
		made.say("Finding a boat")
		local painting = (player :: any).PlayerGui:FindFirstChild("Travel")
		if painting then
			-- stays up while the engine changes servers
			TeleportService:SetTeleportGui(painting)
		end
		while cover == made and Now.inYard() do
			local assets = ReplicatedStorage:FindFirstChild("Assets")
			local ready = (if assets and assets:GetAttribute("Ready") then 0.45 else 0.1)
				+ (if workspace:GetAttribute("WorldReady") then 0.4 else 0)
				+ (if Surfaces.ready then 0.1 else 0)
			made.mend(ready)
			task.wait(0.1)
		end
		if cover == made then
			-- only in Studio: the island is on this same server
			Menu.land(made)
			cover = nil
			Kit.setModal("travel", false)
			gui.Enabled = false
			for _, sign in signs do
				sign.model:Destroy()
			end
			table.clear(signs)
		end
	end)

	while Now.inYard() or Now.still do
		for _, sign in signs do
			draw(sign)
		end
		local seated = player:GetAttribute("Seated")
		title.Text = if seated then "You are in" else "The Waiting Yard"
		note.Text = if seated
			then "Everyone in this square sails together."
			else "Step into a square, alone or with up to three friends."
		task.wait(0.1)
	end
end

return Yard
