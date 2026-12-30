--!strict
-- One book-like window: tabs on top, a list on the left, the chosen entry on
-- the right. Pack, journal, shops and the potter's wheel all use it.
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")
local Kit = require(script.Parent.Kit)
local Sound = require(script.Parent.Parent.Sound)

export type Entry = { id: string, name: string, note: string?, color: Color3?, dim: boolean? }
export type Action = { label: string, primary: boolean?, enabled: boolean?, run: () -> () }
export type Detail = {
	kicker: string?,
	title: string,
	body: string,
	facts: { string }?,
	actions: { Action }?,
	picture: (() -> GuiObject?)?, -- drawn above everything else
}
export type Tab = {
	id: string,
	name: string,
	empty: string,
	entries: () -> { Entry },
	detail: (string) -> Detail?,
}
export type Book = { id: string, title: string, note: (() -> string)?, tabs: { Tab }, closed: (() -> ())? }

local Ledger = {}
local gui: ScreenGui, page: Frame, pop: UIScale
local titleLabel: TextLabel, noteLabel: TextLabel
local tabRow: Frame, rule: Frame
local listFrame: ScrollingFrame, detailFrame: ScrollingFrame
local book: Book? = nil
local tabId, chosen = "", ""

local function clear(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function currentTab(): Tab?
	if not book then
		return nil
	end
	for _, tab in book.tabs do
		if tab.id == tabId then
			return tab
		end
	end
	return book.tabs[1]
end

local function drawDetail(tab: Tab, any: boolean)
	clear(detailFrame)
	local detail = if any then tab.detail(chosen) else nil
	if not detail then
		Kit.text({
			Parent = detailFrame,
			Size = UDim2.new(1, 0, 0, 80),
			Text = if any then "" else tab.empty,
			TextColor3 = Kit.Soft,
		})
		return
	end
	local order = 0
	local function line(props: { [string]: any })
		order += 1
		props.LayoutOrder = order
		props.Size = UDim2.new(1, 0, 0, 0)
		props.AutomaticSize = Enum.AutomaticSize.Y
		props.Parent = detailFrame
		Kit.text(props)
	end
	local picture = detail.picture and detail.picture()
	if picture then
		picture.LayoutOrder = 0
		picture.Parent = detailFrame
	end
	if detail.kicker then
		line({ Text = detail.kicker, TextColor3 = Kit.Rust, TextSize = 14, FontFace = Kit.Strong })
	end
	line({ Text = detail.title, FontFace = Kit.Title, TextSize = 32 })
	line({ Text = detail.body, LineHeight = 1.25 })
	for _, fact in detail.facts or {} do
		line({ Text = fact, TextColor3 = Kit.Soft, TextSize = 15, RichText = true })
	end
	order += 1
	local row = Kit.make("Frame", {
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = detailFrame,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Wraps = true,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Kit.pad(0, 8),
	})
	for i, action in detail.actions or {} do
		Kit.button(action.label, {
			primary = action.primary,
			enabled = action.enabled,
			order = i,
			size = UDim2.fromOffset(138, 42),
		}, action.run).Parent =
			row
	end
end

function Ledger.refresh()
	local tab = currentTab()
	if not book or not tab then
		return
	end
	noteLabel.Text = if book.note then book.note() else ""
	clear(tabRow)
	-- a book with a single page needs no room for tabs
	local top = if #book.tabs > 1 then 108 else 68
	rule.Position = UDim2.fromOffset(28, top)
	for _, column in { listFrame, detailFrame } do
		column.Position = UDim2.fromOffset(column.Position.X.Offset, top + 14)
		column.Size = UDim2.fromOffset(column.Size.X.Offset, 468 - top)
	end
	if #book.tabs > 1 then
		for i, each in book.tabs do
			Kit.button(
				each.name,
				{ order = i, primary = each.id == tab.id, size = UDim2.fromOffset(118, 34) },
				function()
					Ledger.show(each.id)
				end
			).Parent =
				tabRow
		end
	end

	local entries = tab.entries()
	local known = false
	for _, entry in entries do
		known = known or entry.id == chosen
	end
	if not known then
		chosen = if entries[1] then entries[1].id else ""
	end
	local scroll = listFrame.CanvasPosition
	clear(listFrame)
	for i, entry in entries do
		local on = entry.id == chosen
		local row: TextButton = Kit.make("TextButton", {
			LayoutOrder = i,
			AutoButtonColor = false,
			Text = "",
			Size = UDim2.new(1, -10, 0, 44),
			BackgroundColor3 = if on then Kit.Line else Kit.Shade,
			BackgroundTransparency = if on then 0 else 0.45,
			Parent = listFrame,
		}, {
			Kit.round(4),
			Kit.make("Frame", {
				Size = UDim2.fromOffset(10, 10),
				Position = UDim2.new(0, 14, 0.5, -5),
				Rotation = 45,
				BorderSizePixel = 0,
				BackgroundColor3 = entry.color or Kit.Soft,
			}),
			Kit.text({
				Text = entry.name,
				Position = UDim2.fromOffset(36, 0),
				Size = UDim2.new(1, -120, 1, 0),
				TextTransparency = if entry.dim then 0.45 else 0,
				FontFace = if on then Kit.Strong else Kit.Body,
			}),
			Kit.text({
				Text = entry.note or "",
				Position = UDim2.new(1, -96, 0, 0),
				Size = UDim2.new(0, 84, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = Kit.Soft,
				TextSize = 15,
			}),
		})
		row.Activated:Connect(function()
			chosen = entry.id
			Ledger.refresh()
		end)
		if on then
			Kit.focus(row)
		end
	end
	listFrame.CanvasPosition = scroll
	drawDetail(tab, #entries > 0)
end

function Ledger.show(id: string)
	tabId, chosen = id, ""
	listFrame.CanvasPosition = Vector2.zero
	Ledger.refresh()
end

-- The id of the open book, if any.
function Ledger.current(): string?
	return if book then book.id else nil
end

function Ledger.tab(): string
	return tabId
end

function Ledger.close()
	local old = book
	if not old then
		return
	end
	book = nil
	gui.Enabled = false
	Kit.setModal("Ledger", false)
	Kit.focus(nil)
	ContextActionService:UnbindAction("CloseLedger")
	ContextActionService:UnbindAction("TurnLedger")
	if old.closed then
		old.closed()
	end
end

-- The page never grows past a small screen.
local function fit(): number
	local room = (page.Parent :: Frame).Size
	return math.min(1, (room.X.Offset - 16) / page.Size.X.Offset, (room.Y.Offset - 16) / page.Size.Y.Offset)
end

local opening: Tween? = nil
local function settle()
	if opening then
		opening:Cancel()
	end
	local whole = fit()
	pop.Scale = whole * 0.94
	local tween = TweenService:Create(pop, Kit.Open, { Scale = whole })
	opening = tween
	tween:Play()
end

function Ledger.open(new: Book, tab: string?)
	if book then
		Ledger.close()
	end
	book = new
	titleLabel.Text = new.title
	gui.Enabled = true
	Kit.setModal("Ledger", true)
	Ledger.show(tab or new.tabs[1].id)
	settle()
	Sound.play("page", { volume = 0.7, ui = true })
	ContextActionService:BindActionAtPriority("CloseLedger", function(_, state)
		if state == Enum.UserInputState.Begin then
			Ledger.close()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.X, Enum.KeyCode.ButtonB)
	ContextActionService:BindActionAtPriority("TurnLedger", function(_, state, input)
		local open = book
		if state == Enum.UserInputState.Begin and open and #open.tabs > 1 then
			local at = 1
			for i, each in open.tabs do
				at = if each.id == tabId then i else at
			end
			at += if input.KeyCode == Enum.KeyCode.ButtonR1 then 1 else -1
			Ledger.show(open.tabs[(at - 1) % #open.tabs + 1].id)
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1)
end

function Ledger.start()
	local root: Frame
	gui, root = Kit.screen("Ledger", 20)
	gui.Enabled = false
	pop = Kit.make("UIScale", {})
	page = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(900, 500),
		BackgroundColor3 = Kit.Paper,
		Active = true,
		Parent = root,
	}, { Kit.round(8), pop, Kit.make("UIStroke", { Color = Kit.Line, Thickness = 1 }) })
	root:GetPropertyChangedSignal("Size"):Connect(function()
		if book then
			settle() -- a hidden screen only learns its real size once it is shown
		end
	end)
	titleLabel = Kit.text({
		Parent = page,
		FontFace = Kit.Title,
		TextSize = 36,
		Position = UDim2.fromOffset(28, 14),
		Size = UDim2.fromOffset(330, 44),
	})
	noteLabel = Kit.text({
		Parent = page,
		TextColor3 = Kit.Soft,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(1, -342, 0, 17),
		Size = UDim2.fromOffset(240, 36),
	})
	local shut = Kit.button("Close", { size = UDim2.fromOffset(74, 34) }, Ledger.close)
	shut.Position = UDim2.new(1, -86, 0, 18)
	shut.TextSize = 14
	shut.Parent = page
	tabRow = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(28, 64),
		Size = UDim2.new(1, -56, 0, 34),
		Parent = page,
	}, { Kit.list(8, true) })
	rule = Kit.make("Frame", {
		BackgroundColor3 = Kit.Line,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(28, 108),
		Size = UDim2.new(1, -56, 0, 1),
		Parent = page,
	})
	local function scroller(x: number, width: number, gap: number): ScrollingFrame
		return Kit.make("ScrollingFrame", {
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(x, 122),
			Size = UDim2.fromOffset(width, 360),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 5,
			ScrollBarImageColor3 = Kit.Soft,
			Parent = page,
		}, { Kit.list(gap) })
	end
	listFrame = scroller(28, 392, 5)
	detailFrame = scroller(446, 426, 10)
end

return Ledger
