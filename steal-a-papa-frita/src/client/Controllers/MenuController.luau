--!strict
-- Shop (treadmills + base colour), Upgrades, Worlds, Rebirth and Daily windows.
-- Every button only sends a request; the server validates and answers via State.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
local Theme = require(script.Parent.Parent.UI.Theme)
local Windows = require(script.Parent.Parent.UI.Windows)
local State = require(script.Parent.Parent.State)

local MenuController = {}

type Row = { frame: Frame, title: TextLabel, subtitle: TextLabel, button: TextButton, color: Color3 }

local function list(parent: Instance, height: number?): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.fromScale(1, height or 1)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 8
	scroll.ScrollBarImageColor3 = Theme.Brown
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll
	scroll.Parent = parent
	return scroll
end

local function row(parent: Instance, order: number, color: Color3, onClick: () -> ()): Row
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, -12, 0, 78)
	frame.BackgroundColor3 = Theme.White
	frame.LayoutOrder = order
	Components.corner(frame)
	Components.stroke(frame, color, 3)
	local title = Components.text({
		text = "",
		size = UDim2.fromScale(0.62, 0.5),
		position = UDim2.fromScale(0.03, 0.06),
		color = Theme.Brown,
		align = Enum.TextXAlignment.Left,
		maxTextSize = 28,
		parent = frame,
	})
	local subtitle = Components.text({
		text = "",
		size = UDim2.fromScale(0.62, 0.36),
		position = UDim2.fromScale(0.03, 0.56),
		color = Theme.Grey,
		font = Theme.BodyFont,
		align = Enum.TextXAlignment.Left,
		maxTextSize = 20,
		parent = frame,
	})
	local button = Components.button("", color, onClick, frame)
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.fromScale(0.98, 0.5)
	button.Size = UDim2.fromScale(0.3, 0.72)
	frame.Parent = parent
	return { frame = frame, title = title, subtitle = subtitle, button = button, color = color }
end

---------------------------------------------------------------------------

local function buildShop()
	local window = Windows.create("Shop", "TIENDA DE CINTAS", Theme.Orange)
	local scroll = list(window.content, 0.82)
	local rows: { Row } = {}
	for _, def in Treadmills.LIST do
		local r = row(scroll, def.tier, def.color, function()
			Remotes.event("BuyTreadmill"):FireServer(def.tier)
		end)
		r.title.Text = string.format("%s  (+%s/s)", def.name, Format.short(def.speedPerTick))
		rows[def.tier] = r
	end

	-- Base colour palette
	local palette = Instance.new("Frame")
	palette.Size = UDim2.fromScale(1, 0.15)
	palette.Position = UDim2.fromScale(0, 0.85)
	palette.BackgroundTransparency = 1
	palette.Parent = window.content
	Components.text({
		text = "Color de base:",
		size = UDim2.fromScale(0.28, 0.8),
		position = UDim2.fromScale(0, 0.1),
		color = Theme.Brown,
		align = Enum.TextXAlignment.Left,
		parent = palette,
	})
	for i, color in Economy.BASE_COLORS do
		local swatch = Components.button("", color, function()
			Remotes.event("SetBaseColor"):FireServer(i)
		end, palette)
		swatch.Size = UDim2.fromScale(0.09, 0.85)
		swatch.Position = UDim2.fromScale(0.3 + (i - 1) * 0.11, 0.07)
	end

	State.observe(function(state: Types.ClientState)
		for tier, r in rows do
			local def = Treadmills.get(tier)
			if def then
				local owned = tier <= state.treadmillTier
				local isNext = tier == state.treadmillTier + 1
				if owned then
					r.subtitle.Text = "¡Tuya! Corre en ella para ganar velocidad."
					r.button.Text = "TUYA"
					Components.setDisabled(r.button, true, r.color)
				else
					r.subtitle.Text =
						string.format("Requiere %s de velocidad", Format.short(def.speedRequired))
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
	local window = Windows.create("Upgrades", "MEJORAS DE BASE", Theme.Green)
	local scroll = list(window.content)
	local rows: { [string]: Row } = {}
	for i, def in Upgrades.LIST do
		local r = row(scroll, i, Theme.Green, function()
			Remotes.event("BuyUpgrade"):FireServer(def.id)
		end)
		r.title.Text = def.name
		rows[def.id] = r
	end
	State.observe(function(state: Types.ClientState)
		for _, def in Upgrades.LIST do
			local r = rows[def.id]
			local level = (state.upgrades :: any)[def.id] :: number
			r.title.Text = string.format("%s  (Nv. %d/%d)", def.name, level, def.maxLevel)
			r.subtitle.Text = def.description
			if level >= def.maxLevel then
				r.button.Text = "MÁX"
				Components.setDisabled(r.button, true, r.color)
			else
				local cost = def.cost(level)
				r.button.Text = Format.coins(cost)
				Components.setDisabled(r.button, state.coins < cost, r.color)
			end
		end
	end)
end

local function buildWorlds()
	local window = Windows.create("Worlds", "MUNDOS", Theme.Purple)
	local scroll = list(window.content)
	local rows: { [string]: Row } = {}
	for _, def in Worlds.LIST do
		local r = row(scroll, def.order, def.color, function()
			Remotes.event("TeleportWorld"):FireServer(def.id)
			Windows.close()
		end)
		r.title.Text = def.name
		rows[def.id] = r
	end
	State.observe(function(state: Types.ClientState)
		for _, def in Worlds.LIST do
			local r = rows[def.id]
			local unlocked = table.find(state.unlockedWorlds, def.id) ~= nil
			if unlocked then
				r.subtitle.Text = "Desbloqueado"
				r.button.Text = "IR"
				Components.setDisabled(r.button, false, r.color)
			else
				r.subtitle.Text = string.format(
					"Necesitas %s de velocidad (tienes %s)",
					Format.short(def.speedRequired),
					Format.short(state.speed)
				)
				r.button.Text = "BLOQUEADO"
				Components.setDisabled(r.button, true, r.color)
			end
		end
	end)
end

local function buildRebirth()
	local window = Windows.create("Rebirth", "RENACER", Theme.Ketchup)
	local info = Components.text({
		text = "",
		size = UDim2.fromScale(1, 0.62),
		color = Theme.Brown,
		font = Theme.BodyFont,
		maxTextSize = 26,
		parent = window.content,
	})
	local button = Components.button("¡RENACER!", Theme.Ketchup, function()
		Remotes.event("Rebirth"):FireServer()
	end, window.content)
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.fromScale(0.5, 0.98)
	button.Size = UDim2.fromScale(0.5, 0.2)
	State.observe(function(state: Types.ClientState)
		local speedNeeded, coinsNeeded = Economy.rebirthRequirement(state.rebirths)
		local nextSpeedBonus = math.floor(Economy.REBIRTH_SPEED_BONUS * 100)
		local nextIncomeBonus = math.floor(Economy.REBIRTH_INCOME_BONUS * 100)
		info.Text = string.format(
			"Renacimientos: %d\n\nNecesitas: %s velocidad y %s\n\nPIERDES: monedas, velocidad, mundos y cintas\n"
				.. "CONSERVAS: todas tus papas\nGANAS: +%d%% velocidad y +%d%% monedas para siempre",
			state.rebirths,
			Format.short(speedNeeded),
			Format.coins(coinsNeeded),
			nextSpeedBonus,
			nextIncomeBonus
		)
		Components.setDisabled(
			button,
			state.speed < speedNeeded or state.coins < coinsNeeded,
			Theme.Ketchup
		)
	end)
end

local function buildDaily()
	local window = Windows.create("Daily", "PREMIOS DIARIOS", Theme.Gold)
	local grid = Instance.new("Frame")
	grid.Size = UDim2.fromScale(1, 0.7)
	grid.BackgroundTransparency = 1
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromScale(0.23, 0.45)
	layout.CellPadding = UDim2.fromScale(0.02, 0.05)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	grid.Parent = window.content
	local cards: { Frame } = {}
	for day, reward in Economy.DAILY do
		local card = Instance.new("Frame")
		card.BackgroundColor3 = Theme.White
		card.LayoutOrder = day
		Components.corner(card)
		Components.stroke(card, Theme.Gold, 3)
		Components.text({
			text = "Día " .. day,
			size = UDim2.fromScale(0.9, 0.3),
			position = UDim2.fromScale(0.05, 0.05),
			color = Theme.Brown,
			parent = card,
		})
		local what = if reward.kind == "Coins"
			then Format.coins(reward.amount)
			elseif reward.kind == "SpeedBoost" then "Velocidad x2\n"
				.. (reward.amount // 60)
				.. " min"
			else "Papa Rara"
		Components.text({
			text = what,
			size = UDim2.fromScale(0.9, 0.55),
			position = UDim2.fromScale(0.05, 0.4),
			color = Theme.Orange,
			parent = card,
		})
		card.Parent = grid
		cards[day] = card
	end
	local status = Components.text({
		text = "",
		size = UDim2.fromScale(0.6, 0.1),
		position = UDim2.fromScale(0.2, 0.72),
		color = Theme.Brown,
		font = Theme.BodyFont,
		parent = window.content,
	})
	local claim = Components.button("RECLAMAR", Theme.Gold, function()
		Remotes.event("ClaimDaily"):FireServer()
	end, window.content)
	claim.AnchorPoint = Vector2.new(0.5, 1)
	claim.Position = UDim2.fromScale(0.5, 0.99)
	claim.Size = UDim2.fromScale(0.4, 0.15)

	local latest: Types.ClientState? = nil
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
		local nextDay = streak % #Economy.DAILY + 1
		for day, card in cards do
			local stroke = card:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = if day == nextDay then Theme.Ketchup else Theme.Gold
				stroke.Thickness = if day == nextDay then 5 else 3
			end
			card.BackgroundColor3 = if day < nextDay and ready or (day <= streak and not ready)
				then Color3.fromRGB(220, 255, 220)
				else Theme.White
		end
		Components.setDisabled(claim, not ready, Theme.Gold)
		status.Text = if ready
			then "¡Tu premio del día " .. nextDay .. " está listo!"
			else "Siguiente premio en " .. Format.time(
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
