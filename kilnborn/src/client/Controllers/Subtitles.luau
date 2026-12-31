--!strict
-- What people nearby say, without a window: a name and a line under the view.
local TweenService = game:GetService("TweenService")

local Kit = require(script.Parent.Parent.UI.Kit)
local Net = require(script.Parent.Parent.Net)
local Sound = require(script.Parent.Parent.Sound)

local Subtitles = {}
local EASE = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local NAMES = {
	Nib = Color3.fromRGB(255, 206, 150),
	Pell = Color3.fromRGB(168, 204, 240),
}

function Subtitles.start()
	local _, root = Kit.screen("Subtitles", 8)
	local group = Kit.make("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -104),
		Size = UDim2.fromOffset(640, 84),
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Parent = root,
	})
	local function line(y: number, tall: number, size: number, font: Font): TextLabel
		return Kit.text({
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(1, 0, 0, tall),
			TextSize = size,
			FontFace = font,
			TextColor3 = Color3.fromRGB(252, 244, 228),
			TextStrokeColor3 = Kit.Ink,
			TextStrokeTransparency = 0.25,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Top,
			Text = "",
			Parent = group,
		})
	end
	local name, words = line(0, 20, 15, Kit.Strong), line(22, 60, 21, Kit.Body)
	local turn = 0
	Net.on("Say", function(said: { who: string, text: string, seconds: number }?)
		turn += 1
		local mine = turn
		if not said then
			TweenService:Create(group, EASE, { GroupTransparency = 1 }):Play()
			return
		end
		name.Text, words.Text = said.who, said.text
		name.TextColor3 = (NAMES :: any)[said.who] or Kit.Gold
		TweenService:Create(group, EASE, { GroupTransparency = 0 }):Play()
		if said.who == "Nib" then
			-- one small ring for every few words
			local _, spaces = string.gsub(said.text, " ", " ")
			task.spawn(function()
				for i = 0, math.min(4, spaces // 2) do
					Sound.play("ping", { volume = 0.5, pitch = 1.5 + (i % 3) * 0.14, ui = true })
					task.wait(0.26)
				end
			end)
		end
		task.delay(said.seconds, function()
			if turn == mine then
				TweenService:Create(group, EASE, { GroupTransparency = 1 }):Play()
			end
		end)
	end)
end

return Subtitles
