--!strict
-- Visual vocabulary for every client UI: palette, fonts and animation timings.

local Theme = {
	Gold = Color3.fromRGB(255, 194, 26),
	Orange = Color3.fromRGB(255, 138, 31),
	Ketchup = Color3.fromRGB(226, 50, 31),
	Cream = Color3.fromRGB(255, 244, 222),
	Brown = Color3.fromRGB(58, 34, 22),
	Green = Color3.fromRGB(76, 217, 100),
	Blue = Color3.fromRGB(47, 164, 255),
	Purple = Color3.fromRGB(180, 76, 255),
	Grey = Color3.fromRGB(150, 140, 130),
	White = Color3.new(1, 1, 1),

	TitleFont = Enum.Font.FredokaOne,
	BodyFont = Enum.Font.GothamMedium,

	Corner = UDim.new(0, 14),
	StrokeThickness = 3,

	Fast = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Bouncy = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Smooth = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
}

return table.freeze(Theme)
