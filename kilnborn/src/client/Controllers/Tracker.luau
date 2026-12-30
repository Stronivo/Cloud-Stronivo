--!strict
-- What to do next: a small card, a marker in the world, and signs over people
-- who have work or are waiting for news.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Dialogue = require(Shared.Dialogue)
local Journal = require(Shared.Util.Journal)
local WorldDef = require(Shared.WorldDef)
local Chart = require(script.Parent.Chart)
local Kit = require(script.Parent.Parent.UI.Kit)
local Options = require(script.Parent.Parent.UI.Options)
local Satchel = require(script.Parent.Satchel)
local Store = require(script.Parent.Parent.Store)

local Tracker = {}

local function floating(name: string, size: Vector2, reach: number): (Part, BillboardGui, TextLabel)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency, part.Size = 1, Vector3.one
	part.Parent = workspace
	local gui = Kit.make("BillboardGui", {
		Size = UDim2.fromOffset(size.X, size.Y),
		AlwaysOnTop = true,
		MaxDistance = reach,
		LightInfluence = 0,
		Enabled = false,
		Adornee = part,
		Parent = part,
	})
	local label = Kit.text({
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Color3.fromRGB(255, 220, 150),
		TextStrokeColor3 = Kit.Ink,
		TextStrokeTransparency = 0.3,
		FontFace = Kit.Strong,
		TextSize = 16,
		Parent = gui,
	})
	return part, gui, label
end

function Tracker.start()
	local _, root = Kit.screen("Tracker", 5)
	local side = Kit.make("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 12),
		Size = UDim2.fromOffset(300, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = root,
	}, { Kit.list(8) })
	local row = Kit.make("Frame", {
		LayoutOrder = 1,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 36),
		Parent = side,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})
	local entries: { { name: string, key: string, wide: number, run: () -> () } } = {
		{
			name = "Pack",
			key = "B",
			wide = 92,
			run = function()
				Satchel.toggle("pack")
			end,
		},
		{
			name = "Journal",
			key = "J",
			wide = 112,
			run = function()
				Satchel.toggle("journal")
			end,
		},
		{ name = "Map", key = "M", wide = 92, run = Chart.toggle },
		{
			name = "Settings",
			key = "K",
			wide = 122,
			run = function()
				if not Kit.isModal() then
					Options.open()
				end
			end,
		},
	}
	ContextActionService:BindAction("OpenOptions", function(_, state)
		if state == Enum.UserInputState.Begin then
			entries[4].run()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.K)
	for i, entry in entries do
		local button =
			Kit.button(entry.name, { order = i, size = UDim2.fromOffset(entry.wide, 36) }, entry.run)
		button.Parent = row
		local function hint()
			-- on a small touch screen the page is drawn at 0.7, so 62 comes out at 44
			local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
			local tall = if touch then 62 else 36
			row.Size = UDim2.new(1, 0, 0, tall)
			button.Size = UDim2.fromOffset(entry.wide, tall)
			button.TextSize = if touch then 18 else 15
			local keys = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
			button.Text = if keys then `{entry.name} ({entry.key})` else entry.name
		end
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(hint)
		hint()
	end
	local card = Kit.make("Frame", {
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Kit.Paper,
		BackgroundTransparency = 0.08,
		Visible = false,
		Parent = side,
	}, { Kit.round(6), Kit.pad(16, 12), Kit.list(4) })
	local title = Kit.text({
		LayoutOrder = 1,
		FontFace = Kit.Title,
		TextSize = 24,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = card,
	})
	local step = Kit.text({
		LayoutOrder = 2,
		TextSize = 15,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = card,
	})

	local spot, spotGui, spotText = floating("QuestMarker", Vector2.new(150, 44), math.huge)
	local signs = {}
	for id, person in Dialogue do
		local site = WorldDef.site(person.site)
		local x, z = site.x + person.offset[1], site.z + person.offset[2]
		local part, gui, label = floating("Sign_" .. id, Vector2.new(40, 44), 160)
		part.Position = Vector3.new(x, WorldDef.heightAt(x, z) + 9.5, z)
		label.TextSize = 38
		signs[id] = { gui = gui, label = label }
	end

	local hasPlace = false
	Store.watch(function(profile)
		local guide = Journal.guide(profile)
		card.Visible = guide ~= nil
		hasPlace = guide ~= nil and guide.x ~= nil
		if guide then
			title.Text = guide.title
			step.Text = guide.text .. (if guide.amount > 1 then `  {guide.count} / {guide.amount}` else "")
			if guide.x and guide.z then
				local h = math.max(WorldDef.heightAt(guide.x, guide.z), 0)
				spot.Position = Vector3.new(guide.x, h + 14, guide.z)
			end
		end
		for id, sign in signs do
			local waiting, offers = #Journal.waiting(profile, id) > 0, #Journal.offers(profile, id) > 0
			sign.gui.Enabled = waiting or offers
			sign.label.Text = if waiting then "?" else "!"
		end
	end)

	while true do
		task.wait(0.2)
		local character = Players.LocalPlayer.Character
		if character and hasPlace then
			local gap = ((character:GetPivot().Position - spot.Position) * Vector3.new(1, 0, 1)).Magnitude
			spotGui.Enabled = gap > 45
			spotText.Text = `◆\n{math.floor(gap / 5 + 0.5) * 5} studs`
		else
			spotGui.Enabled = false
		end
	end
end

return Tracker
