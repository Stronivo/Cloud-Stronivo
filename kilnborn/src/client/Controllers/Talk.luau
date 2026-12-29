--!strict
-- The conversation panel: one line at a time, then the answers.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Kit = require(script.Parent.Parent.UI.Kit)
local Net = require(script.Parent.Parent.Net)
local Satchel = require(script.Parent.Satchel)

type Option = { id: string, label: string, hint: string?, locked: boolean }
type Payload = {
	npc: string,
	name: string,
	title: string,
	lines: { string },
	options: { Option },
	bench: boolean?,
}

local Talk = {}
local gui: ScreenGui, speech: TextLabel, nameLabel: TextLabel, titleLabel: TextLabel
local answers: Frame, onward: TextButton
local now: Payload? = nil
local index, reveal = 1, nil :: Tween?
local began = Vector3.zero
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five }

local function where(): Vector3
	local character = Players.LocalPlayer.Character
	return if character then character:GetPivot().Position else Vector3.zero
end

local function hide()
	now = nil
	gui.Enabled = false
	Kit.setModal("Talk", false)
	Kit.focus(nil)
	ContextActionService:UnbindAction("TalkOn")
	ContextActionService:UnbindAction("TalkPick")
	ContextActionService:UnbindAction("TalkLeave")
end

local function leave()
	Net.fire("DialogueChoice", "bye")
	hide()
end

local function answer(option: Option)
	local payload = now
	if not payload or option.locked then
		return
	end
	if option.id == "shop" then
		hide()
		Net.fire("DialogueChoice", "shop")
		Satchel.openShop(payload.npc)
		return
	end
	Net.fire("DialogueChoice", option.id)
	if option.id == "bye" then
		hide()
	end
end

local function showAnswers()
	local payload = now
	if not payload then
		return
	end
	onward.Visible, answers.Visible = false, true
	local first: GuiObject? = nil
	for i, option in payload.options do
		local text = `{i}.  {option.label}` .. (if option.hint then `   ({option.hint})` else "")
		local button = Kit.button(text, {
			order = i,
			left = true,
			enabled = not option.locked,
			primary = option.id == "accept",
			size = UDim2.new(1, 0, 0, 38),
		}, function()
			answer(option)
		end)
		button.Parent = answers
		first = first or button
	end
	Kit.focus(first)
end

local function showLine()
	local payload = now
	if not payload then
		return
	end
	for _, child in answers:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	answers.Visible, onward.Visible = false, true
	speech.Text = payload.lines[index] or ""
	speech.MaxVisibleGraphemes = 0
	local count = utf8.len(speech.Text) or #speech.Text
	local tween = TweenService:Create(
		speech,
		TweenInfo.new(math.max(0.1, count / 65), Enum.EasingStyle.Linear),
		{ MaxVisibleGraphemes = count }
	)
	reveal = tween
	tween.Completed:Once(function()
		if reveal == tween then
			reveal = nil
			speech.MaxVisibleGraphemes = -1
			if now == payload and index >= #payload.lines then
				showAnswers()
			end
		end
	end)
	tween:Play()
	Kit.focus(onward)
end

-- First press finishes the line, the next one moves on.
local function advance()
	if not now or answers.Visible then
		return
	end
	if reveal then
		local tween = reveal
		reveal = nil
		tween:Cancel()
		speech.MaxVisibleGraphemes = -1
		if index >= #now.lines then
			showAnswers()
		end
	elseif index < #now.lines then
		index += 1
		showLine()
	end
end

local function open(payload: Payload?)
	if not payload then
		if now then
			hide()
		end
		return
	end
	if payload.bench then
		Satchel.openBench()
		return
	end
	if not now then
		began = where()
	end
	now, index = payload, 1
	nameLabel.Text, titleLabel.Text = payload.name, payload.title
	gui.Enabled = true
	Kit.setModal("Talk", true)
	ContextActionService:BindActionAtPriority("TalkOn", function(_, state)
		if state == Enum.UserInputState.Begin then
			advance()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.E, Enum.KeyCode.Return)
	ContextActionService:BindActionAtPriority("TalkPick", function(_, state, input)
		local pick = table.find(KEYS, input.KeyCode)
		local option = pick and now and answers.Visible and now.options[pick]
		if state == Enum.UserInputState.Begin and option then
			answer(option)
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, table.unpack(KEYS))
	ContextActionService:BindActionAtPriority("TalkLeave", function(_, state)
		if state == Enum.UserInputState.Begin then
			leave()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.X, Enum.KeyCode.ButtonB)
	showLine()
end

function Talk.start()
	local root: Frame
	gui, root = Kit.screen("Talk", 15)
	gui.Enabled = false
	local panel = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -22),
		Size = UDim2.fromOffset(760, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Kit.Paper,
		Active = true,
		Parent = root,
	}, {
		Kit.round(8),
		Kit.pad(28, 18),
		Kit.list(8),
		Kit.make("UIStroke", { Color = Kit.Line, Thickness = 1 }),
	})
	nameLabel = Kit.text({
		LayoutOrder = 1,
		FontFace = Kit.Title,
		TextSize = 32,
		Size = UDim2.new(1, 0, 0, 34),
		Parent = panel,
	})
	titleLabel = Kit.text({
		LayoutOrder = 2,
		TextColor3 = Kit.Rust,
		TextSize = 14,
		FontFace = Kit.Strong,
		Size = UDim2.new(1, 0, 0, 18),
		Parent = panel,
	})
	speech = Kit.text({
		LayoutOrder = 3,
		TextSize = 19,
		LineHeight = 1.2,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, 78),
		Parent = panel,
	})
	onward = Kit.button("Continue", { order = 4, size = UDim2.fromOffset(130, 38) }, advance)
	onward.Parent = panel
	answers = Kit.make("Frame", {
		LayoutOrder = 5,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = panel,
	}, { Kit.list(6) })

	Net.on("Dialogue", open)
	RunService.Heartbeat:Connect(function()
		if now and (where() - began).Magnitude > 16 then
			leave()
		end
	end)
end

return Talk
