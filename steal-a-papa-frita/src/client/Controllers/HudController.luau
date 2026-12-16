--!strict
-- HUD: compact glass currency pills at the top (cash, Speed, income), the event
-- timer under them and the side menu (icon tiles with a red dot when something is
-- waiting: a daily reward or a collection reward to claim).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Format"))
local Papas = require(Shared:WaitForChild("Config"):WaitForChild("Papas"))
local Rarity = require(Shared:WaitForChild("Rarity"))
local Types = require(Shared:WaitForChild("Types"))
local Components = require(script.Parent.Parent.UI.Components)
local Sections = require(script.Parent.Parent.UI.Sections)
local Theme = require(script.Parent.Parent.UI.Theme)
local Windows = require(script.Parent.Parent.UI.Windows)
local State = require(script.Parent.Parent.State)

local HudController = {
	eventLabel = (nil :: any) :: TextLabel,
}

type Counter = { label: TextLabel, value: NumberValue, frame: Frame }

local function counter(
	parent: Instance,
	glyph: string,
	color: Color3,
	order: number,
	format: (number) -> string
): Counter
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(170, 44)
	frame.LayoutOrder = order
	Components.glass(frame, UDim.new(1, 0))
	local badge =
		Components.icon(frame, glyph, color, UDim2.fromScale(0.84, 0.84), UDim2.fromScale(0, 0.08))
	badge.Position = UDim2.new(0, 4, 0.08, 0)
	local label = Components.text({
		text = "0",
		size = UDim2.fromScale(0.66, 0.7),
		position = UDim2.fromScale(0.3, 0.15),
		color = Theme.White,
		align = Enum.TextXAlignment.Left,
		maxTextSize = 30,
		parent = frame,
	})
	frame.Parent = parent
	local value = Instance.new("NumberValue")
	value.Changed:Connect(function(v)
		label.Text = format(v)
	end)
	return { label = label, value = value, frame = frame }
end

local function animateTo(c: Counter, target: number)
	if math.abs(target - c.value.Value) < 1 then
		c.value.Value = target
		return
	end
	local grew = target > c.value.Value
	TweenService:Create(c.value, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Value = target })
		:Play()
	if grew then
		Components.pop(c.frame)
	end
end

-- One square tile of the side menu.
local function menuTile(parent: Instance, section: Sections.Section, order: number): Frame
	local tile = Instance.new("TextButton")
	tile.Name = section.id
	tile.AutoButtonColor = false
	tile.Text = ""
	tile.LayoutOrder = order
	tile.BackgroundColor3 = section.color
	Components.corner(tile, UDim.new(0, 14))
	Components.sheen(tile, 0.25)
	Components.stroke(tile, Theme.shade(section.color, 0.35), 2)
	Components.squish(tile)
	Components.text({
		text = section.icon,
		size = UDim2.fromScale(0.62, 0.5),
		position = UDim2.fromScale(0.19, 0.08),
		maxTextSize = 60,
		parent = tile,
	})
	Components.text({
		text = section.label,
		size = UDim2.fromScale(0.92, 0.26),
		position = UDim2.fromScale(0.04, 0.66),
		color = Theme.White,
		strokeColor = Theme.shade(section.color, 0.6),
		maxTextSize = 16,
		parent = tile,
	})
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.92, 0.08)
	dot.Size = UDim2.fromScale(0.24, 0.24)
	dot.BackgroundColor3 = Theme.Ketchup
	dot.Visible = false
	Components.corner(dot, UDim.new(1, 0))
	Components.stroke(dot, Theme.White, 2)
	dot.Parent = tile
	tile.Activated:Connect(function()
		local sounds = require(script.Parent.SoundController) :: any
		sounds.play("Click")
		Windows.toggle(section.id)
	end)
	tile.Parent = parent
	return dot
end

local function dailyReady(state: Types.ClientState): boolean
	local daily = state.daily
	return daily.lastClaim == 0 or os.time() - daily.lastClaim >= Economy.DAILY_COOLDOWN
end

local function indexRewardReady(state: Types.ClientState): boolean
	for _, info in Rarity.LIST do
		if not state.indexRewards[info.id] then
			local total, have = 0, 0
			for _, def in Papas.LIST do
				if def.rarity == info.id then
					total += 1
					if state.index[def.id] then
						have += 1
					end
				end
			end
			if total > 0 and have >= total then
				return true
			end
		end
	end
	return false
end

function HudController.init(_self: any)
	local gui = Components.screen()

	-- Currency pills
	local top = Instance.new("Frame")
	top.Name = "TopBar"
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.new(0.5, 0, 0, 10)
	top.Size = UDim2.fromOffset(540, 44)
	top.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 10)
	layout.Parent = top
	top.Parent = gui

	local coins = counter(top, "$", Theme.Gold, 1, Format.short)
	local speed = counter(top, "»", Theme.Blue, 2, Format.short)
	local income = counter(top, "+", Theme.Green, 3, function(v)
		return Format.coins(v) .. "/s"
	end)

	-- Event timer under the pills
	local eventLabel = Components.text({
		text = "",
		size = UDim2.fromOffset(420, 24),
		position = UDim2.new(0.5, -210, 0, 60),
		color = Theme.Gold,
		strokeColor = Theme.Ink,
		maxTextSize = 22,
		parent = gui,
	})
	eventLabel.Name = "EventTimer"
	HudController.eventLabel = eventLabel

	-- Side menu: glass rail with square tiles, below the Roblox chat window
	local menu = Instance.new("Frame")
	menu.Name = "Menu"
	-- Tiles of 66 px (about 50 px on a phone after scaling: easy to tap). Desktop:
	-- 2 x 3 rail on the left. Phones: 3 x 2 block in the top-left corner, so the
	-- touch thumbstick (bottom-left) stays free.
	local function layoutMenu()
		if Components.isCompact() then
			menu.AnchorPoint = Vector2.new(0, 0)
			menu.Position = UDim2.new(0, 10, 0, 52)
			menu.Size = UDim2.fromOffset(8 + 66 * 3 + 8 * 2 + 8, 8 + 66 * 2 + 8 + 8)
		else
			menu.AnchorPoint = Vector2.new(0, 0.5)
			menu.Position = UDim2.new(0, 10, 0.6, 0)
			menu.Size = UDim2.fromOffset(8 + 66 + 8 + 66 + 8, 8 + 66 * 3 + 8 * 2 + 8)
		end
	end
	layoutMenu()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutMenu)
	end
	Components.glass(menu, UDim.new(0, 20))
	menu.ZIndex = 9 -- above the window backdrop: switch windows with one click
	Components.padding(menu, 8)
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(66, 66)
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = menu
	menu.Parent = gui
	local dots: { [string]: Frame } = {}
	for i, section in Sections.LIST do
		dots[section.id] = menuTile(menu, section, i)
	end

	local latest: Types.ClientState? = nil
	local function refreshDots()
		local state = latest
		if state then
			dots.Daily.Visible = dailyReady(state)
			dots.Index.Visible = indexRewardReady(state)
		end
	end
	State.observe(function(state)
		latest = state
		animateTo(coins, state.coins)
		animateTo(speed, state.speed)
		animateTo(income, state.incomePerSecond)
		refreshDots()
	end)
	task.spawn(function()
		while true do
			task.wait(5)
			refreshDots()
		end
	end)
end

return HudController
