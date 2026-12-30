--!strict
-- Shaping your person: glaze, seam, face, hair and cloth, shown live on the
-- figure in Stage. The server hears about it only when the look is kept.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Looks = require(ReplicatedStorage:WaitForChild("Shared").Looks)
local Kit = require(script.Parent.Kit)
local Stage = require(script.Parent.Parent.Stage)

local Creator = {}
type Look = { [string]: string }
type Slot = { key: string, title: string, pose: string, swatch: boolean, order: { string } }
local SLOTS: { Slot } = {
	{
		key = "glaze",
		title = "Painting",
		pose = "body",
		swatch = true,
		order = {
			"cobalt",
			"skyglaze",
			"midnight",
			"celadon",
			"terracotta",
			"ivory",
			"inkwash",
			"oxblood",
			"umber",
			"ochre",
		},
	},
	{
		key = "seam",
		title = "Mended with",
		pose = "body",
		swatch = true,
		order = { "gold", "copper", "silver", "ember" },
	},
	{
		key = "mask",
		title = "Face",
		pose = "face",
		swatch = false,
		order = { "round", "tall", "split", "brow" },
	},
	{
		key = "crest",
		title = "Hair",
		pose = "face",
		swatch = false,
		order = { "none", "spout", "handles", "reeds", "fin" },
	},
	{
		key = "shawl",
		title = "Cloth",
		pose = "body",
		swatch = true,
		order = { "rust", "moss", "plum", "bone", "tide", "soot" },
	},
}

local function named(slot: Slot, id: string): string
	local value = (Looks :: any)[slot.key][id]
	return if type(value) == "string" then value else (string.gsub(id, "^%l", string.upper))
end

-- `done` gets the finished look, or nil when the player goes back.
function Creator.open(root: Frame, start: Look, confirm: string, done: (Look?) -> ())
	local look = table.clone(start)
	local connections: { RBXScriptConnection } = {}
	local refresh: { () -> () } = {}
	local pending = false

	-- dragging anywhere beside the panel turns the figure
	local grip = Kit.make("TextButton", {
		Name = "Grip",
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -420, 1, 0),
		Parent = root,
	})
	local dragging: number?
	table.insert(
		connections,
		grip.InputBegan:Connect(function(input: InputObject)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				dragging = input.Position.X
			end
		end)
	)
	table.insert(
		connections,
		UserInputService.InputChanged:Connect(function(input)
			if
				dragging
				and (
					input.UserInputType == Enum.UserInputType.MouseMovement
					or input.UserInputType == Enum.UserInputType.Touch
				)
			then
				Stage.turn((input.Position.X - dragging) * 0.5)
				dragging = input.Position.X
			elseif input.KeyCode == Enum.KeyCode.Thumbstick2 and math.abs(input.Position.X) > 0.2 then
				Stage.turn(input.Position.X * 6)
			end
		end)
	)
	table.insert(
		connections,
		UserInputService.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				dragging = nil
			end
		end)
	)

	local panel = Kit.make("Frame", {
		Name = "Creator",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -28, 0.5, 0),
		Size = UDim2.new(0, 392, 1, -48),
		BackgroundColor3 = Kit.Paper,
		BackgroundTransparency = 0.04,
		Active = true,
		Parent = root,
	}, {
		Kit.round(8),
		Kit.pad(24, 20),
		Kit.make("UISizeConstraint", { MaxSize = Vector2.new(392, 640) }),
	})
	Kit.text({
		Text = "Shape your clay",
		FontFace = Kit.Title,
		TextSize = 34,
		Size = UDim2.new(1, 0, 0, 38),
		Parent = panel,
	})
	local list = Kit.make("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 48),
		Size = UDim2.new(1, 8, 1, -106),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Kit.Line,
		Selectable = false,
		Parent = panel,
	}, {
		Kit.list(16),
		Kit.make("UIPadding", {
			PaddingRight = UDim.new(0, 12),
			PaddingLeft = UDim.new(0, 3),
			PaddingTop = UDim.new(0, 3),
			PaddingBottom = UDim.new(0, 6),
		}),
	})

	local function show()
		for _, each in refresh do
			each()
		end
		-- several changes in one frame dress the figure once
		if not pending then
			pending = true
			task.defer(function()
				pending = false
				Stage.dress(look)
			end)
		end
	end

	local first: GuiObject?
	for index, slot in SLOTS do
		local row = Kit.make("Frame", {
			LayoutOrder = index,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = list,
		}, { Kit.list(8) })
		local heading = Kit.text({
			LayoutOrder = 1,
			RichText = true,
			TextSize = 15,
			TextColor3 = Kit.Soft,
			Size = UDim2.new(1, 0, 0, 20),
			Parent = row,
		})
		table.insert(refresh, function()
			heading.Text = `{slot.title}  <font color="#2f282d"><b>{named(slot, look[slot.key])}</b></font>`
		end)
		local options = Kit.make("Frame", {
			LayoutOrder = 2,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = row,
		}, {
			Kit.make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Wraps = true,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 10),
			}),
		})
		for i, id in slot.order do
			local function pick()
				look[slot.key] = id
				Stage.pose(slot.pose)
				show()
			end
			local option: TextButton
			if slot.swatch then
				local c = (Looks :: any)[slot.key][id]
				option = Kit.make("TextButton", {
					LayoutOrder = i,
					Text = "",
					AutoButtonColor = false,
					Size = UDim2.fromOffset(52, 46),
					BackgroundColor3 = Color3.fromRGB(c[1], c[2], c[3]),
				}, { Kit.round(8) })
				option.Activated:Connect(pick)
			else
				option = Kit.button(named(slot, id), { order = i, size = UDim2.fromOffset(150, 44) }, pick)
			end
			option.Name = slot.key .. "_" .. id
			local ring = Kit.make("UIStroke", {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Kit.Rust,
				Thickness = 3,
				Parent = option,
			})
			table.insert(refresh, function()
				ring.Enabled = look[slot.key] == id
			end)
			option.Parent = options
			first = first or option
		end
	end

	local function finish(result: Look?)
		for _, connection in connections do
			connection:Disconnect()
		end
		GuiService.SelectedObject = nil
		grip:Destroy()
		panel:Destroy()
		done(result)
	end
	local buttons = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundTransparency = 1,
		Parent = panel,
	}, { Kit.list(8, true) })
	Kit.button("Back", { order = 1, size = UDim2.new(0, 76, 1, 0) }, function()
		finish(nil)
	end).Parent =
		buttons
	Kit.button("Surprise me", { order = 2, size = UDim2.new(0, 112, 1, 0) }, function()
		for _, slot in SLOTS do
			look[slot.key] = slot.order[math.random(#slot.order)]
		end
		Stage.pose("body")
		show()
	end).Parent =
		buttons
	Kit.button(confirm, { order = 3, primary = true, size = UDim2.new(1, -204, 1, 0) }, function()
		finish(look)
	end).Parent =
		buttons

	Stage.pose("body")
	show()
	Kit.focus(first)
end

return Creator
