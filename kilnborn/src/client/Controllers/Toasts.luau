--!strict
-- Short messages from the server: loot, levels, warnings.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Kit = require(script.Parent.Parent.UI.Kit)
local Net = require(script.Parent.Parent.Net)
local Sound = require(script.Parent.Parent.Sound)

local Toasts = {}
local MAX, STAY = 4, 3.6
-- Built in start(); other controllers call it for local hints.
function Toasts.show(_text: string, _kind: string?) end

local TINT = {
	info = Color3.fromRGB(248, 238, 218),
	loot = Color3.fromRGB(240, 200, 112),
	level = Color3.fromRGB(160, 214, 184),
	danger = Color3.fromRGB(236, 112, 84),
}

function Toasts.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Toasts"
	gui.ResetOnSpawn = false
	local column = Instance.new("Frame")
	column.AnchorPoint = Vector2.new(0.5, 0)
	column.Position = UDim2.new(0.5, 0, 0, 124)
	column.Size = UDim2.new(0.9, 0, 0, 160)
	column.BackgroundTransparency = 1
	column.Parent = gui
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 6)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = column
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local order, live = 0, {} :: { TextLabel }
	function Toasts.show(text: string, kind: string?)
		order += 1
		local label = Instance.new("TextLabel")
		label.LayoutOrder = order
		label.AutomaticSize = Enum.AutomaticSize.XY
		label.BackgroundColor3 = Color3.fromRGB(38, 32, 36)
		label.BackgroundTransparency = 1
		label.TextTransparency = 1
		label.FontFace = Kit.Body
		label.TextSize = 18
		label.TextWrapped = true
		label.TextColor3 = TINT[kind or "info"] or TINT.info
		label.Text = text
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 5), UDim.new(0, 6)
		pad.Parent = label
		Instance.new("UICorner", label).CornerRadius = UDim.new(0, 6)
		label.Parent = column
		table.insert(live, label)
		if #live > MAX then
			table.remove(live, 1):Destroy()
		end
		TweenService
			:Create(label, TweenInfo.new(0.2), { TextTransparency = 0, BackgroundTransparency = 0.25 })
			:Play()
		task.delay(STAY, function()
			local at = table.find(live, label)
			if at then
				table.remove(live, at)
				local fade = TweenService:Create(
					label,
					TweenInfo.new(0.4),
					{ TextTransparency = 1, BackgroundTransparency = 1 }
				)
				fade.Completed:Once(function()
					label:Destroy()
				end)
				fade:Play()
			end
		end)
	end
	Net.on("Notify", function(text: string, kind: string?)
		Toasts.show(text, kind)
		if kind == "loot" or kind == "level" then
			Sound.play(kind, { volume = 0.6, ui = true })
		end
	end)
end

return Toasts
