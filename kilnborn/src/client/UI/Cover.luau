--!strict
-- The painted view shown while something large is loading or being travelled to.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local Surfaces = require(script.Parent.Parent.Controllers.Surfaces)

local Cover = {}
local player = Players.LocalPlayer
local SLOW = TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local QUICK = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local WIDTH, LINKS = 430, 30 -- the seam under the title
local TIP_TIME = 6

type Keys = { key: string, pad: string, touch: string }
local TIPS: { { say: string, keys: Keys? } } = {
	{ say = "A crack is not an end. Here it is mended in gold, and shown." },
	{ say = "%s slips you out from under a heavy blow.", keys = { key = "Q", pad = "B", touch = "Dodge" } },
	{ say = "The Great Kiln has burned for longer than anyone can count. It is going out." },
	{ say = "%s draws the bow.", keys = { key = "R", pad = "L2", touch = "Bow" } },
	{ say = "Water shines at the edge of the Paperwood. Rivers cut every land from the next." },
	{ say = "%s opens your journal.", keys = { key = "J", pad = "D-pad left", touch = "Journal" } },
}

Cover.Width = WIDTH

local function tween(object: Instance, info: TweenInfo, goal: { [string]: any })
	TweenService:Create(object, info, goal):Play()
end

function Cover.screen(name: string, order: number): ScreenGui
	return Kit.make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = order,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
end

-- A jagged gold line that mends from left to right. Returns its progress setter.
function Cover.seam(parent: Instance, order: number): (number) -> ()
	local holder = Kit.make("Frame", {
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(WIDTH, 30),
		Parent = parent,
	})
	local dice = Random.new(11)
	local links: { Frame } = {}
	local function line(a: Vector2, b: Vector2, thick: number): Frame
		local way = b - a
		return Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
			Size = UDim2.fromOffset(way.Magnitude + thick * 0.6, thick),
			Rotation = math.deg(math.atan2(way.Y, way.X)),
			BackgroundColor3 = Kit.Gold,
			BorderSizePixel = 0,
			BackgroundTransparency = 0.82,
			Parent = holder,
		})
	end
	local from = Vector2.new(0, 15)
	for i = 1, LINKS do
		local to = Vector2.new(i / LINKS * WIDTH, 15 + dice:NextNumber(-7, 7))
		local main = line(from, to, 3)
		links[i] = main
		if i % 6 == 3 then
			local twig =
				line(to, to + Vector2.new(dice:NextNumber(5, 12), dice:NextNumber(9, 13) * (-1) ^ i), 2)
			main:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
				twig.BackgroundTransparency = main.BackgroundTransparency
			end)
		end
		from = to
	end
	local shown = 0
	return function(progress: number)
		local upTo = math.floor(progress * LINKS + 0.01)
		for i = shown + 1, upTo do
			tween(links[i], QUICK, { BackgroundTransparency = 0 })
		end
		shown = math.max(shown, upTo)
	end
end

function Cover.tip(index: number): string
	local entry = TIPS[(index - 1) % #TIPS + 1]
	if not entry.keys then
		return entry.say
	end
	local using = UserInputService.PreferredInput
	local label = if using == Enum.PreferredInput.Touch
		then entry.keys.touch
		elseif using == Enum.PreferredInput.Gamepad then entry.keys.pad
		else entry.keys.key
	return string.format(entry.say, label)
end

export type Travel = { mend: (number) -> (), say: (string) -> (), close: () -> () }

-- A whole travelling screen: the painting, a title, who comes along.
function Cover.travel(title: string, names: { string }): Travel
	local gui = Cover.screen("Travel", 95)
	local ground = Kit.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Kit.Ink,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		Parent = gui,
	})
	local picture: ImageLabel = Kit.make("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ImageTransparency = 1,
		ScaleType = Enum.ScaleType.Crop,
		Parent = ground,
	})
	tween(ground, QUICK, { BackgroundTransparency = 0 })
	task.spawn(function()
		picture.ImageContent = Surfaces.paint("vista")
		tween(picture, SLOW, { ImageTransparency = 0.35 })
	end)
	local front, root = Kit.screen("TravelText", 96)
	local column = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.56),
		Size = UDim2.fromOffset(WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = root,
	}, { Kit.list(8) })
	local pale = Color3.fromRGB(250, 242, 226)
	local function line(order: number, text: string, size: number, font: Font): TextLabel
		return Kit.text({
			LayoutOrder = order,
			Text = text,
			TextSize = size,
			FontFace = font,
			TextColor3 = pale,
			TextStrokeColor3 = Kit.Ink,
			TextStrokeTransparency = 0.55,
			TextXAlignment = Enum.TextXAlignment.Center,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = column,
		})
	end
	line(1, title, 54, Kit.Title)
	local mend = Cover.seam(column, 2)
	line(3, table.concat(names, "   ·   "), 20, Kit.Strong)
	local hint = line(4, Cover.tip(1), 17, Kit.Body)
	local doing = line(5, "", 14, Kit.Body)
	local open, began = true, os.clock()
	task.spawn(function()
		while open do
			hint.Text = Cover.tip(1 + math.floor((os.clock() - began) / TIP_TIME))
			task.wait(0.5)
		end
	end)
	return {
		mend = mend,
		say = function(text)
			doing.Text = text
		end,
		close = function()
			if not open then
				return
			end
			open = false
			front:Destroy()
			tween(picture, SLOW, { ImageTransparency = 1 })
			tween(ground, SLOW, { BackgroundTransparency = 1 })
			task.delay(1, function()
				gui:Destroy()
			end)
		end,
	}
end
Cover.TipTime = TIP_TIME

return Cover
