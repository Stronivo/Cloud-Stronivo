--!strict
-- Shop (treadmills + base colour), Upgrades, Zones, Rebirth and Daily windows.
-- Every button only sends a request; the server validates and answers via State.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Format"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Treadmills = require(Config:WaitForChild("Treadmills"))
local Types = require(Shared:WaitForChild("Types"))
local Upgrades = require(Config:WaitForChild("Upgrades"))
local Worlds = require(Config:WaitForChild("Worlds"))

local Components = require(script.Parent.Parent.UI.Components)
local Sections = require(script.Parent.Parent.UI.Sections)
local Theme = require(script.Parent.Parent.UI.Theme)
local Windows = require(script.Parent.Parent.UI.Windows)
local State = require(script.Parent.Parent.State)

local MenuController = {}

type Row = {
	frame: Frame,
	title: TextLabel,
	subtitle: TextLabel,
	tag: TextLabel,
	button: TextButton,
	color: Color3,
}

local UPGRADE_ICONS: { [string]: string } = {
	Slots = "📦",
	LockDuration = "🔒",
	CollectMultiplier = "💰",
	OfflineEarnings = "🌙",
}

local ZONE_ICONS: { [string]: string } = {
	Farm = "🌾",
	City = "🏙️",
	Desert = "🌵",
	Candy = "🍭",
	Frozen = "❄️",
	Mushroom = "🍄",
	Jungle = "🌴",
	Volcano = "🌋",
}

local function window(id: string): Windows.Window
	local section = Sections.get(id)
	return Windows.create(id, section.title, section.color, section.icon)
end

local function list(parent: Instance, height: number?, top: number?): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.fromScale(1, height or 1)
	scroll.Position = UDim2.fromScale(0, top or 0)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = Theme.Grey
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll
	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 2)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = scroll
	scroll.Parent = parent
	return scroll
end

-- A card row: icon, title + small tag, subtitle, action button on the right.
local function row(
	parent: Instance,
	order: number,
	color: Color3,
	icon: string,
	onClick: () -> ()
): Row
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 76)
	frame.BackgroundColor3 = Theme.Card
	frame.LayoutOrder = order
	Components.corner(frame)
	Components.stroke(frame, Theme.Line, 1.5)
	local accent = Instance.new("Frame")
	accent.Size = UDim2.new(0, 5, 0.7, 0)
	accent.Position = UDim2.new(0, 0, 0.15, 0)
	accent.BackgroundColor3 = color
	accent.BorderSizePixel = 0
	Components.corner(accent, UDim.new(1, 0))
	accent.Parent = frame
	Components.icon(frame, icon, color, UDim2.fromScale(0.66, 0.66), UDim2.new(0, 14, 0.17, 0))
	local title = Components.text({
		text = "",
		size = UDim2.new(0.52, 0, 0.4, 0),
		position = UDim2.new(0, 76, 0.12, 0),
		color = Theme.Text,
		align = Enum.TextXAlignment.Left,
		maxTextSize = 24,
		parent = frame,
	})
	local subtitle = Components.text({
		text = "",
		size = UDim2.new(0.52, 0, 0.3, 0),
		position = UDim2.new(0, 76, 0.56, 0),
		color = Theme.TextDim,
		font = Theme.BodyFont,
		align = Enum.TextXAlignment.Left,
		maxTextSize = 17,
		parent = frame,
	})
	local tag = Components.text({
		text = "",
		size = UDim2.new(0.14, 0, 0.3, 0),
		position = UDim2.new(0.66, -72, 0.14, 0),
		color = Theme.shade(color, 0.2),
		font = Theme.BoldFont,
		align = Enum.TextXAlignment.Right,
		maxTextSize = 15,
		parent = frame,
	})
	local button = Components.button("", color, onClick, frame)
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -12, 0.5, 0)
	button.Size = UDim2.new(0.25, 0, 0, 48)
	frame.Parent = parent
	return {
		frame = frame,
		title = title,
		subtitle = subtitle,
		tag = tag,
		button = button,
		color = color,
	}
end

local function sectionLabel(parent: Instance, text: string, position: UDim2, size: UDim2): TextLabel
	return Components.text({
		text = text,
		size = size,
		position = position,
		color = Theme.TextDim,
		font = Theme.BoldFont,
		align = Enum.TextXAlignment.Left,
		maxTextSize = 18,
		parent = parent,
	})
end

---------------------------------------------------------------------------

local function buildShop()
	local w = window("Shop")
	sectionLabel(
		w.content,
		"TREADMILLS  ·  train in your base to get faster",
		UDim2.fromScale(0, 0),
		UDim2.fromScale(1, 0.06)
	)
	local scroll = list(w.content, 0.72, 0.07)
	local rows: { Row } = {}
	for _, def in Treadmills.LIST do
		local r = row(scroll, def.tier, def.color, "🏃", function()
			Remotes.event("BuyTreadmill"):FireServer(def.tier)
		end)
		r.title.Text = def.name
		r.tag.Text = string.format("+%s/s", Format.short(def.speedPerTick))
		rows[def.tier] = r
	end

	-- Base colour palette
	local palette = Instance.new("Frame")
	palette.Size = UDim2.fromScale(1, 0.16)
	palette.Position = UDim2.fromScale(0, 0.83)
	palette.BackgroundColor3 = Theme.Card
	Components.corner(palette)
	Components.stroke(palette, Theme.Line, 1.5)
	palette.Parent = w.content
	sectionLabel(palette, "BASE COLOR", UDim2.fromScale(0.03, 0.25), UDim2.fromScale(0.22, 0.5))
	for i, color in Economy.BASE_COLORS do
		local swatch = Instance.new("TextButton")
		swatch.Text = ""
		swatch.AutoButtonColor = false
		swatch.AnchorPoint = Vector2.new(0, 0.5)
		swatch.Size = UDim2.fromScale(0.7, 0.7)
		swatch.SizeConstraint = Enum.SizeConstraint.RelativeYY
		swatch.Position = UDim2.new(0.27 + (i - 1) * 0.11, 0, 0.5, 0)
		swatch.BackgroundColor3 = color
		Components.corner(swatch, UDim.new(1, 0))
		Components.sheen(swatch, 0.2)
		Components.stroke(swatch, Theme.shade(color, 0.3), 2)
		Components.squish(swatch)
		swatch.Activated:Connect(function()
			Remotes.event("SetBaseColor"):FireServer(i)
		end)
		swatch.Parent = palette
	end

	State.observe(function(state: Types.ClientState)
		for tier, r in rows do
			local def = Treadmills.get(tier)
			if def then
				local owned = tier <= state.treadmillTier
				local isNext = tier == state.treadmillTier + 1
				if owned then
					r.subtitle.Text = "Owned · installed in your base"
					r.button.Text = "OWNED ✓"
					Components.setDisabled(r.button, true, r.color)
				else
					r.subtitle.Text = string.format(
						"Needs %s Speed (you: %s)",
						Format.short(def.speedRequired),
						Format.short(state.speed)
					)
					r.button.Text = Format.coins(def.price)
					local affordable = isNext
						and state.coins >= def.price
						and state.speed >= def.speedRequired
					Components.setDisabled(r.button, not affordable, r.color)
				end
			end
		end
	end)
end

local function buildUpgrades()
	local w = window("Upgrades")
	local scroll = list(w.content)
	local rows: { [string]: Row } = {}
	for i, def in Upgrades.LIST do
		local r = row(scroll, i, Theme.Green, UPGRADE_ICONS[def.id] or "⭐", function()
			Remotes.event("BuyUpgrade"):FireServer(def.id)
		end)
		r.title.Text = def.name
		rows[def.id] = r
	end
	State.observe(function(state: Types.ClientState)
		for _, def in Upgrades.LIST do
			local r = rows[def.id]
			local level = (state.upgrades :: any)[def.id] :: number
			r.tag.Text = string.format("LV %d/%d", level, def.maxLevel)
			r.subtitle.Text = def.description
			if level >= def.maxLevel then
				r.button.Text = "MAX"
				Components.setDisabled(r.button, true, r.color)
			else
				local cost = def.cost(level)
				r.button.Text = Format.coins(cost)
				Components.setDisabled(r.button, state.coins < cost, r.color)
			end
		end
	end)
end

-- Zones along the road: how fast the parents run and whether you can outrun them.
-- No teleports into zones (you run there); the first row sends you to your base.
local function buildWorlds()
	local w = window("Worlds")
	local scroll = list(w.content)
	local home = row(scroll, 0, Theme.Gold, "🏠", function()
		Remotes.event("TeleportWorld"):FireServer("Home")
		Windows.close()
	end)
	home.title.Text = "My Base"
	home.subtitle.Text = "Back to your base (not while carrying a Papa)"
	home.button.Text = "GO HOME"
	local rows: { [string]: Row } = {}
	for _, def in Worlds.LIST do
		local r = row(scroll, def.order, def.color, ZONE_ICONS[def.id] or "📍", function() end)
		r.title.Text = string.format("%d. %s", def.order, def.name)
		r.tag.Text = string.format("PARENTS %d", def.parentSpeed)
		rows[def.id] = r
	end
	State.observe(function(state: Types.ClientState)
		local walk = Economy.walkSpeed(state.speed) * Economy.WILD_CARRY_SLOWDOWN
		for _, def in Worlds.LIST do
			local r = rows[def.id]
			local fastEnough = walk > def.parentSpeed
			r.subtitle.Text = if def.speedRequired > 0
				then string.format(
					"Needs %s Speed · you have %s",
					Format.short(def.speedRequired),
					Format.short(state.speed)
				)
				else "Easy start: anyone can outrun these parents"
			r.button.Text = if fastEnough then "FAST ENOUGH" else "TOO SLOW"
			Components.setDisabled(r.button, not fastEnough, r.color)
		end
	end)
end

local function infoCard(
	parent: Instance,
	title: string,
	body: string,
	color: Color3,
	position: UDim2
): TextLabel
	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(0.315, 0.42)
	card.Position = position
	card.BackgroundColor3 = Theme.tint(color, 0.88)
	Components.corner(card)
	Components.stroke(card, Theme.tint(color, 0.5), 1.5)
	Components.text({
		text = title,
		size = UDim2.fromScale(0.9, 0.24),
		position = UDim2.fromScale(0.05, 0.08),
		color = Theme.shade(color, 0.25),
		maxTextSize = 22,
		parent = card,
	})
	local label = Components.text({
		text = body,
		size = UDim2.fromScale(0.9, 0.56),
		position = UDim2.fromScale(0.05, 0.36),
		color = Theme.Text,
		font = Theme.BodyFont,
		maxTextSize = 19,
		parent = card,
	})
	card.Parent = parent
	return label
end

local function requirementBar(
	parent: Instance,
	label: string,
	color: Color3,
	position: UDim2
): (TextLabel, (number) -> ())
	local holder = Instance.new("Frame")
	holder.Size = UDim2.fromScale(0.48, 0.16)
	holder.Position = position
	holder.BackgroundTransparency = 1
	holder.Parent = parent
	local text = sectionLabel(holder, label, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.45))
	local bar, set = Components.progressBar(holder, color)
	bar.Size = UDim2.fromScale(1, 0.38)
	bar.Position = UDim2.fromScale(0, 0.55)
	return text, set
end

local function buildRebirth()
	local w = window("Rebirth")
	local count = Components.text({
		text = "",
		size = UDim2.fromScale(1, 0.1),
		color = Theme.Text,
		maxTextSize = 30,
		parent = w.content,
	})
	infoCard(
		w.content,
		"YOU LOSE",
		"Cash, Speed\nand treadmills",
		Theme.Ketchup,
		UDim2.fromScale(0, 0.12)
	)
	infoCard(
		w.content,
		"YOU KEEP",
		"Every Papa\nin your base",
		Theme.Blue,
		UDim2.fromScale(0.3425, 0.12)
	)
	local gain = infoCard(w.content, "YOU GAIN", "", Theme.Green, UDim2.fromScale(0.685, 0.12))
	local speedText, setSpeed = requirementBar(w.content, "", Theme.Blue, UDim2.fromScale(0, 0.58))
	local cashText, setCash = requirementBar(w.content, "", Theme.Gold, UDim2.fromScale(0.52, 0.58))
	local button = Components.button("REBIRTH!", Theme.Ketchup, function()
		Remotes.event("Rebirth"):FireServer()
	end, w.content)
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.fromScale(0.5, 1)
	button.Size = UDim2.fromScale(0.42, 0.16)
	State.observe(function(state: Types.ClientState)
		local speedNeeded, coinsNeeded = Economy.rebirthRequirement(state.rebirths)
		count.Text = string.format("Rebirths: %d", state.rebirths)
		gain.Text = string.format(
			"+%d%% Speed\n+%d%% cash\nforever",
			math.floor(Economy.REBIRTH_SPEED_BONUS * 100),
			math.floor(Economy.REBIRTH_INCOME_BONUS * 100)
		)
		speedText.Text =
			string.format("SPEED  %s / %s", Format.short(state.speed), Format.short(speedNeeded))
		cashText.Text =
			string.format("CASH  %s / %s", Format.coins(state.coins), Format.coins(coinsNeeded))
		setSpeed(state.speed / speedNeeded)
		setCash(state.coins / coinsNeeded)
		Components.setDisabled(
			button,
			state.speed < speedNeeded or state.coins < coinsNeeded,
			Theme.Ketchup
		)
	end)
end

type DayCard = { frame: Frame, stroke: UIStroke, check: TextLabel, badge: TextLabel }

local function buildDaily()
	local w = window("Daily")
	local grid = Instance.new("Frame")
	grid.Size = UDim2.fromScale(1, 0.62)
	grid.BackgroundTransparency = 1
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromScale(0.13, 0.9)
	layout.CellPadding = UDim2.fromScale(0.0135, 0)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	grid.Parent = w.content
	local cards: { DayCard } = {}
	for day, reward in Economy.DAILY do
		local card = Instance.new("Frame")
		card.BackgroundColor3 = Theme.Card
		card.LayoutOrder = day
		Components.corner(card)
		local stroke = Components.stroke(card, Theme.Line, 1.5)
		local badge = Components.text({
			text = "DAY " .. day,
			size = UDim2.fromScale(0.9, 0.14),
			position = UDim2.fromScale(0.05, 0.05),
			color = Theme.TextDim,
			font = Theme.BoldFont,
			maxTextSize = 16,
			parent = card,
		})
		local icon = if reward.kind == "Coins"
			then "💰"
			elseif reward.kind == "SpeedBoost" then "⚡"
			else "🥔"
		Components.text({
			text = icon,
			size = UDim2.fromScale(0.7, 0.34),
			position = UDim2.fromScale(0.15, 0.22),
			maxTextSize = 60,
			parent = card,
		})
		local what = if reward.kind == "Coins"
			then Format.coins(reward.amount)
			elseif reward.kind == "SpeedBoost" then "x2 Speed\n" .. (reward.amount // 60) .. " min"
			else "Rare\nPapa"
		Components.text({
			text = what,
			size = UDim2.fromScale(0.9, 0.3),
			position = UDim2.fromScale(0.05, 0.62),
			color = Theme.Text,
			maxTextSize = 18,
			parent = card,
		})
		local check = Components.text({
			text = "✓",
			size = UDim2.fromScale(0.5, 0.3),
			position = UDim2.fromScale(0.25, 0.25),
			color = Theme.Green,
			strokeColor = Theme.White,
			maxTextSize = 60,
			parent = card,
		})
		check.ZIndex = 3
		check.Visible = false
		card.Parent = grid
		cards[day] = { frame = card, stroke = stroke, check = check, badge = badge }
	end
	local streakBar, setStreak = Components.progressBar(w.content, Theme.Gold)
	streakBar.Size = UDim2.fromScale(0.8, 0.035)
	streakBar.Position = UDim2.fromScale(0.1, 0.66)
	local status = Components.text({
		text = "",
		size = UDim2.fromScale(0.8, 0.08),
		position = UDim2.fromScale(0.1, 0.72),
		color = Theme.Text,
		font = Theme.BodyFont,
		maxTextSize = 22,
		parent = w.content,
	})
	local claim = Components.button("CLAIM", Theme.Gold, function()
		Remotes.event("ClaimDaily"):FireServer()
	end, w.content)
	claim.AnchorPoint = Vector2.new(0.5, 1)
	claim.Position = UDim2.fromScale(0.5, 1)
	claim.Size = UDim2.fromScale(0.36, 0.15)

	local latest: Types.ClientState? = nil
	local pulse: Tween? = nil
	local function refresh()
		local state = latest
		if not state then
			return
		end
		local now = os.time()
		local daily = state.daily
		local ready = daily.lastClaim == 0 or now - daily.lastClaim >= Economy.DAILY_COOLDOWN
		local streak = daily.streak
		if daily.lastClaim > 0 and now - daily.lastClaim > Economy.DAILY_WINDOW then
			streak = 0
		end
		local claimed = streak % #Economy.DAILY -- days already taken in this cycle
		if not ready and claimed == 0 and streak > 0 then
			claimed = #Economy.DAILY
		end
		local nextDay = streak % #Economy.DAILY + 1
		for day, card in cards do
			local done = day <= claimed
			local today = ready and day == nextDay
			card.check.Visible = done
			card.frame.BackgroundColor3 = if done
				then Theme.tint(Theme.Green, 0.85)
				elseif today then Theme.tint(Theme.Gold, 0.8)
				else Theme.Card
			card.stroke.Color = if today
				then Theme.Gold
				elseif done then Theme.tint(Theme.Green, 0.4)
				else Theme.Line
			card.stroke.Thickness = if today then 3 else 1.5
			card.badge.TextColor3 = if today then Theme.shade(Theme.Gold, 0.4) else Theme.TextDim
		end
		setStreak(claimed / #Economy.DAILY)
		Components.setDisabled(claim, not ready, Theme.Gold)
		if ready and not pulse then
			local scale = claim:FindFirstChildOfClass("UIScale")
			if scale then
				local tween = TweenService:Create(
					scale,
					TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ Scale = 1.06 }
				)
				tween:Play()
				pulse = tween
			end
		elseif not ready and pulse then
			pulse:Cancel()
			pulse = nil
		end
		status.Text = if ready
			then "Day " .. nextDay .. " reward is ready!"
			else "Next reward in " .. Format.time(
				Economy.DAILY_COOLDOWN - (now - daily.lastClaim)
			)
	end
	State.observe(function(state)
		latest = state
		refresh()
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			if Windows.isOpen("Daily") then
				refresh()
			end
		end
	end)
end

function MenuController.init(_self: any)
	buildShop()
	buildUpgrades()
	buildWorlds()
	buildRebirth()
	buildDaily()
end

return MenuController
