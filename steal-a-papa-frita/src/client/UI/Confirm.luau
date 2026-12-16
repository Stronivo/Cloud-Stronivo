--!strict
-- Confirmation dialog on top of everything (used before selling or releasing a
-- Papa). Confirm.ask(title, body, confirmText, color, onConfirm). Cancel, clicking
-- the dim background or opening another dialog closes it without doing anything.

local TweenService = game:GetService("TweenService")

local Components = require(script.Parent.Components)
local Theme = require(script.Parent.Theme)

local Confirm = {}

local overlay: TextButton? = nil
local card: Frame
local titleLabel: TextLabel
local bodyLabel: TextLabel
local yesButton: TextButton
local pending: (() -> ())? = nil
local yesColor = Theme.Green

local function close()
	pending = nil
	if overlay then
		overlay.Visible = false
	end
end

local function build()
	local gui = Components.screen()
	local o = Instance.new("TextButton")
	o.Name = "ConfirmOverlay"
	o.Text = ""
	o.AutoButtonColor = false
	o.Size = UDim2.fromScale(3, 3)
	o.Position = UDim2.fromScale(-1, -1)
	o.BackgroundColor3 = Color3.new(0, 0, 0)
	o.BackgroundTransparency = 0.45
	o.ZIndex = 60
	o.Visible = false
	o.Activated:Connect(close)
	o.Parent = gui
	overlay = o

	card = Instance.new("Frame")
	card.Name = "ConfirmCard"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(420, 220)
	card.BackgroundColor3 = Theme.Surface
	card.ZIndex = 61
	card.Visible = false
	Components.corner(card, Theme.CornerLarge)
	Components.stroke(card, Theme.Line, 2)
	Instance.new("UIScale").Parent = card
	card.Parent = gui
	o:GetPropertyChangedSignal("Visible"):Connect(function()
		card.Visible = o.Visible
	end)

	titleLabel = Components.text({
		text = "",
		size = UDim2.new(1, -40, 0, 40),
		position = UDim2.fromOffset(20, 18),
		color = Theme.Text,
		maxTextSize = 28,
		parent = card,
	})
	bodyLabel = Components.text({
		text = "",
		size = UDim2.new(1, -40, 0, 70),
		position = UDim2.fromOffset(20, 62),
		color = Theme.TextDim,
		font = Theme.BodyFont,
		maxTextSize = 20,
		parent = card,
	})
	local cancel = Components.button("CANCEL", Theme.Grey, close, card)
	cancel.Name = "CancelButton"
	cancel.AnchorPoint = Vector2.new(0, 1)
	cancel.Position = UDim2.new(0, 20, 1, -18)
	cancel.Size = UDim2.new(0.5, -30, 0, 50)
	yesButton = Components.button("CONFIRM", Theme.Green, function()
		local callback = pending
		close()
		if callback then
			callback()
		end
	end, card)
	yesButton.Name = "ConfirmButton"
	yesButton.AnchorPoint = Vector2.new(1, 1)
	yesButton.Position = UDim2.new(1, -20, 1, -18)
	yesButton.Size = UDim2.new(0.5, -30, 0, 50)
end

function Confirm.ask(
	title: string,
	body: string,
	confirmText: string,
	color: Color3,
	onConfirm: () -> ()
)
	if not overlay then
		build()
	end
	titleLabel.Text = title
	bodyLabel.Text = body
	yesButton.Text = confirmText
	yesColor = color
	Components.setDisabled(yesButton, false, yesColor)
	pending = onConfirm
	local o = overlay :: TextButton
	o.Visible = true
	local scale = card:FindFirstChildOfClass("UIScale") :: UIScale
	scale.Scale = 0.85
	TweenService:Create(scale, Theme.Bouncy, { Scale = 1 }):Play()
end

function Confirm.isOpen(): boolean
	return overlay ~= nil and (overlay :: TextButton).Visible
end

return Confirm
