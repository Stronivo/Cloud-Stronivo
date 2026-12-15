--!strict
-- Architecture kit: palette, materials and small builders shared by every map
-- module, so all buildings speak the same visual language (stone plinth, dark
-- metal frame, glass, warm wood, one gold accent).

local Kit = {}

Kit.Palette = table.freeze({
	Stone = Color3.fromRGB(214, 206, 192),
	StoneDark = Color3.fromRGB(168, 158, 142),
	Frame = Color3.fromRGB(58, 63, 75),
	FrameLight = Color3.fromRGB(92, 98, 112),
	Wood = Color3.fromRGB(154, 107, 67),
	WoodDark = Color3.fromRGB(110, 74, 46),
	Floor = Color3.fromRGB(226, 219, 205),
	FloorDark = Color3.fromRGB(190, 181, 165),
	Rubber = Color3.fromRGB(46, 48, 54),
	Glass = Color3.fromRGB(190, 225, 240),
	Accent = Color3.fromRGB(245, 184, 46),
	Cream = Color3.fromRGB(255, 246, 228),
	Ink = Color3.fromRGB(34, 37, 48),
	Green = Color3.fromRGB(76, 190, 100),
	Red = Color3.fromRGB(226, 70, 60),
	Blue = Color3.fromRGB(64, 150, 235),
	Grass = Color3.fromRGB(95, 181, 72),
	Lamp = Color3.fromRGB(255, 226, 170),
})

local P = Kit.Palette

export type PartProps = {
	name: string?,
	size: Vector3,
	cframe: CFrame,
	color: Color3?,
	material: Enum.Material?,
	shape: Enum.PartType?,
	transparency: number?,
	reflectance: number?,
	collide: boolean?,
	query: boolean?,
	touch: boolean?,
	castShadow: boolean?,
	parent: Instance,
}

function Kit.part(props: PartProps): Part
	local p = Instance.new("Part")
	p.Name = props.name or "Part"
	p.Anchored = true
	p.Size = props.size
	p.CFrame = props.cframe
	p.Color = props.color or P.Stone
	p.Material = props.material or Enum.Material.SmoothPlastic
	if props.shape then
		p.Shape = props.shape
	end
	p.Transparency = props.transparency or 0
	p.Reflectance = props.reflectance or 0
	p.CanCollide = if props.collide == nil then true else props.collide
	p.CanQuery = if props.query == nil then true else props.query
	p.CanTouch = if props.touch == nil then false else props.touch
	p.CastShadow = if props.castShadow == nil then true else props.castShadow
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.parent
	return p
end

function Kit.wedge(props: PartProps): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = props.name or "Wedge"
	w.Anchored = true
	w.Size = props.size
	w.CFrame = props.cframe
	w.Color = props.color or P.Stone
	w.Material = props.material or Enum.Material.SmoothPlastic
	w.CanCollide = if props.collide == nil then true else props.collide
	w.CanTouch = false
	w.Parent = props.parent
	return w
end

function Kit.folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

function Kit.model(name: string, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- Vertical cylinder (Roblox cylinders run along X, so it is rotated upright).
-- `cframe` is the centre of the cylinder.
function Kit.cylinder(
	name: string,
	cframe: CFrame,
	diameter: number,
	height: number,
	color: Color3,
	material: Enum.Material,
	parent: Instance
): Part
	return Kit.part({
		name = name,
		size = Vector3.new(height, diameter, diameter),
		cframe = cframe * CFrame.Angles(0, 0, math.pi / 2),
		color = color,
		material = material,
		shape = Enum.PartType.Cylinder,
		parent = parent,
	})
end

-- Glass pane: see-through, not hit by camera/raycasts so it never blocks the view.
function Kit.glass(name: string, size: Vector3, cframe: CFrame, parent: Instance): Part
	return Kit.part({
		name = name,
		size = size,
		cframe = cframe,
		color = P.Glass,
		material = Enum.Material.Glass,
		transparency = 0.72,
		reflectance = 0.05,
		query = false,
		castShadow = false,
		parent = parent,
	})
end

-- Dark metal beam between two points (any orientation).
function Kit.beam(
	name: string,
	a: Vector3,
	b: Vector3,
	thickness: number,
	color: Color3?,
	parent: Instance
): Part
	local length = (b - a).Magnitude
	return Kit.part({
		name = name,
		size = Vector3.new(thickness, thickness, length),
		cframe = CFrame.lookAt((a + b) / 2, b),
		color = color or P.Frame,
		material = Enum.Material.Metal,
		parent = parent,
	})
end

export type TextOptions = {
	text: string,
	face: Enum.NormalId?,
	color: Color3?,
	background: Color3?,
	weight: Enum.FontWeight?,
	pixelsPerStud: number?,
	stroke: boolean?,
}

-- Text on a part face, in the game's display font (Builder Sans). TextScaled stops
-- at 100 px, so the default 20 px/stud lets text grow up to 5 studs tall.
function Kit.text(target: BasePart, options: TextOptions): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = options.face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = options.pixelsPerStud or 20
	gui.LightInfluence = 0
	gui.Parent = target
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = options.background or P.Ink
	label.BackgroundTransparency = if options.background then 0 else 1
	label.TextColor3 = options.color or P.Cream
	label.FontFace = Font.new(
		"rbxasset://fonts/families/BuilderSans.json",
		options.weight or Enum.FontWeight.Bold
	)
	label.TextScaled = true
	label.Text = options.text
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.06, 0)
	padding.PaddingRight = UDim.new(0.06, 0)
	padding.PaddingTop = UDim.new(0.12, 0)
	padding.PaddingBottom = UDim.new(0.12, 0)
	padding.Parent = label
	if options.stroke then
		local stroke = Instance.new("UIStroke")
		stroke.Color = P.Ink
		stroke.Thickness = 2
		stroke.Parent = label
	end
	label.Parent = gui
	return label
end

-- Warm ceiling light: a thin glowing strip with a soft downward SurfaceLight.
function Kit.ceilingLight(cframe: CFrame, length: number, parent: Instance): Part
	local strip = Kit.part({
		name = "CeilingLight",
		size = Vector3.new(length, 0.25, 0.6),
		cframe = cframe,
		color = Color3.fromRGB(214, 190, 150), -- dimmed so Bloom does not blow it out
		material = Enum.Material.Neon,
		collide = false,
		query = false,
		castShadow = false,
		parent = parent,
	})
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 120
	light.Range = 18
	light.Brightness = 1.4
	light.Color = P.Lamp
	light.Shadows = false
	light.Parent = strip
	return strip
end

return Kit
