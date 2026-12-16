--!strict
-- Visual vocabulary for every client UI (see docs/UI_DESIGN_SYSTEM.md).
-- Dark glass surfaces for the HUD, light cards inside windows, one accent colour
-- per section, Builder Sans everywhere, thin strokes, soft shadows.

local Theme = {
	-- Accents (one per section)
	Gold = Color3.fromRGB(255, 196, 46),
	Orange = Color3.fromRGB(255, 140, 50),
	Ketchup = Color3.fromRGB(235, 72, 60),
	Green = Color3.fromRGB(64, 200, 110),
	Blue = Color3.fromRGB(64, 150, 255),
	Purple = Color3.fromRGB(150, 100, 255),

	-- Neutrals
	Ink = Color3.fromRGB(22, 24, 34), -- HUD glass
	InkSoft = Color3.fromRGB(38, 41, 56),
	Surface = Color3.fromRGB(246, 244, 240), -- window body
	Card = Color3.new(1, 1, 1),
	Line = Color3.fromRGB(225, 220, 212),
	Text = Color3.fromRGB(30, 32, 44),
	TextDim = Color3.fromRGB(120, 118, 130),
	Grey = Color3.fromRGB(170, 168, 178),
	White = Color3.new(1, 1, 1),
	Cream = Color3.fromRGB(255, 246, 228),
	-- Kept for older callers: dark outline / text colour
	Brown = Color3.fromRGB(30, 32, 44),

	TitleFont = Enum.Font.BuilderSansExtraBold,
	BoldFont = Enum.Font.BuilderSansBold,
	BodyFont = Enum.Font.BuilderSansMedium,

	Corner = UDim.new(0, 12),
	CornerLarge = UDim.new(0, 18),
	StrokeThickness = 1.5,
	GlassTransparency = 0.18,

	Fast = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Bouncy = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Smooth = TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
}

-- Darker shade of a colour (button lips, pressed states).
function Theme.shade(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

-- Lighter tint of a colour (card backgrounds, highlights).
function Theme.tint(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

return table.freeze(Theme)
