--!strict
-- The settings page. Changes are heard at once; the server keeps them in the
-- profile, so they are there next time.
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local Net = require(script.Parent.Parent.Net)
local Quality = require(script.Parent.Parent.Quality)
local Shake = require(script.Parent.Parent.Shake)
local Sound = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)

local Options = {}
local WIDE, BAR = 460, 214
local gui: ScreenGui?, pop: UIScale?, first: GuiObject?
local whenClosed: (() -> ())? = nil
local now = { music = 0.6, sfx = 0.8, shake = true, detail = "auto" }
local DETAIL = { auto = "Automatic", full = "Full", light = "Light" }
local NEXT = { auto = "full", full = "light", light = "auto" }
local redraw: { () -> () } = {}

local function send(name: string)
	Net.fire("SetSetting", name, (now :: any)[name])
end

local function line(title: string, note: string, order: number, parent: Instance): Frame
	return Kit.make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 62),
		BackgroundTransparency = 1,
		Parent = parent,
	}, {
		Kit.text({ Text = title, FontFace = Kit.Strong, Size = UDim2.new(1, 0, 0, 22) }),
		Kit.text({
			Text = note,
			TextSize = 13,
			TextColor3 = Kit.Soft,
			Position = UDim2.fromOffset(0, 24),
			Size = UDim2.fromOffset(130, 34),
			TextYAlignment = Enum.TextYAlignment.Top,
		}),
	})
end

-- A bar to drag, with a step button on each side for pads and small fingers.
local function slider(name: string, title: string, note: string, order: number, parent: Instance)
	local row = line(title, note, order, parent)
	local bar = Kit.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -46, 0, 14),
		Size = UDim2.fromOffset(BAR, 34),
		BackgroundTransparency = 1,
		Parent = row,
	}, {
		Kit.make("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.new(1, 0, 0, 6),
			BackgroundColor3 = Kit.Line,
		}, { Kit.round(3) }),
	})
	local fill = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(0, 0, 0, 6),
		BackgroundColor3 = Kit.Rust,
		Parent = bar,
	}, { Kit.round(3) })
	local knob = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(20, 20),
		BackgroundColor3 = Kit.Paper,
		Parent = bar,
	}, { Kit.round(10), Kit.make("UIStroke", { Color = Kit.Rust, Thickness = 2 }) })
	local function draw()
		local value = (now :: any)[name]
		fill.Size = UDim2.new(value, 0, 0, 6)
		knob.Position = UDim2.fromScale(value, 0.5)
	end
	table.insert(redraw, draw)
	local function set(value: number)
		(now :: any)[name] = math.clamp(math.round(value * 20) / 20, 0, 1)
		Sound.levels(now.music, now.sfx)
		draw()
	end
	local finger: InputObject? = nil
	local function follow(input: InputObject)
		set((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X)
	end
	bar.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			finger = input
			follow(input)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if finger and (input == finger or input.UserInputType == Enum.UserInputType.MouseMovement) then
			follow(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if finger and input == finger then
			finger = nil
			send(name)
			Sound.play("click", { volume = 0.5, ui = true })
		end
	end)
	for i, sign in { "-", "+" } do
		local button = Kit.button(sign, { size = UDim2.fromOffset(34, 34) }, function()
			set((now :: any)[name] + (if i == 1 then -0.1 else 0.1))
			send(name)
		end)
		button.Name = name .. sign
		button.TextSize, button.TextWrapped = 20, false -- the padding leaves no room to wrap in
		button.AnchorPoint = Vector2.new(1, 0)
		button.Position = UDim2.new(1, if i == 1 then -46 - BAR - 12 else 0, 0, 14)
		button.Parent = row
		first = first or button
	end
end

local function build()
	local screen, root = Kit.screen("Options", 60) -- over the main menu too
	screen.Enabled = false
	gui = screen
	local scale = Kit.make("UIScale", {})
	pop = scale
	local page = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDE + 60, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Kit.Paper,
		Active = true,
		Parent = root,
	}, {
		Kit.round(8),
		Kit.pad(30, 24),
		Kit.list(12),
		scale,
		Kit.make("UIStroke", { Color = Kit.Line, Thickness = 1 }),
	})
	Kit.text({
		Text = "Settings",
		FontFace = Kit.Title,
		TextSize = 36,
		Size = UDim2.new(1, 0, 0, 44),
		Parent = page,
	})
	slider("music", "Music", "Tunes and drums", 1, page)
	slider("sfx", "Sounds", "The world, fights and buttons", 2, page)
	local row = line("Camera shake", "Eruptions, thunder and heavy blows", 3, page)
	local toggle: TextButton
	toggle = Kit.button("On", { size = UDim2.fromOffset(110, 36) }, function()
		now.shake = not now.shake
		for _, draw in redraw do
			draw()
		end
		send("shake")
		if now.shake then
			Shake.add(0.5)
		end
	end)
	toggle.Name = "shake"
	toggle.AnchorPoint = Vector2.new(1, 0)
	toggle.Position = UDim2.new(1, 0, 0, 12)
	toggle.Parent = row
	table.insert(redraw, function()
		toggle.Text = if now.shake then "On" else "Off"
	end)
	local looks = line("Picture", "Light runs better on phones", 4, page)
	local detail: TextButton
	detail = Kit.button("Automatic", { size = UDim2.fromOffset(130, 36) }, function()
		now.detail = (NEXT :: any)[now.detail] or "auto"
		for _, draw in redraw do
			draw()
		end
		Quality.try(now.detail)
		send("detail")
	end)
	detail.Name = "detail"
	detail.AnchorPoint = Vector2.new(1, 0)
	detail.Position = UDim2.new(1, 0, 0, 12)
	detail.Parent = looks
	table.insert(redraw, function()
		detail.Text = (DETAIL :: any)[now.detail] or DETAIL.auto
	end)
	Kit.button("Done", { order = 9, primary = true, size = UDim2.new(1, 0, 0, 44) }, Options.close).Parent =
		page
end

function Options.close()
	if not gui or not gui.Enabled then
		return
	end
	gui.Enabled = false
	Kit.setModal("Options", false)
	Kit.focus(nil)
	ContextActionService:UnbindAction("CloseOptions")
	if whenClosed then
		whenClosed()
		whenClosed = nil
	end
end

function Options.open(closed: (() -> ())?)
	if not gui then
		build()
	end
	if (gui :: ScreenGui).Enabled then
		return
	end
	whenClosed = closed
	if Store.profile then
		now = table.clone(Store.profile.settings)
	end
	for _, draw in redraw do
		draw()
	end
	(gui :: ScreenGui).Enabled = true
	Kit.setModal("Options", true)
	local scale = pop :: UIScale
	scale.Scale = 0.94
	TweenService:Create(scale, Kit.Open, { Scale = 1 }):Play()
	Sound.play("page", { volume = 0.7, ui = true })
	Kit.focus(first)
	ContextActionService:BindActionAtPriority("CloseOptions", function(_, state)
		if state == Enum.UserInputState.Begin then
			Options.close()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3100, Enum.KeyCode.X, Enum.KeyCode.ButtonB)
end

return Options
