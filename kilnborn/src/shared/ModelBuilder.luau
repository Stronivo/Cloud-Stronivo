--!strict
-- Builds models. Those with meshes (made by blender/build.py, unpacked by the
-- Meshes system into ReplicatedStorage.Assets.<model>) are cloned from there;
-- the rest are put together from the shape specs in Models and Figure.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollectionService = game:GetService("CollectionService")

local Arms = require(script.Parent.Arms)
local Figure = require(script.Parent.Figure)

local ModelBuilder = {}

-- Ellipsoids are drawn by a sphere mesh on a smaller box, so they collide
-- close to their visible outline instead of at the corners.
local CORE = 0.74
local SOFT = { canopy = true, feather = true, sail = true, fan = true, fluff = true }

export type Options = { scale: number?, anchored: boolean?, collide: boolean? }

-- Finds the meshes of a model. Some come in variants, <name>_1 and up; `pick`
-- (0 to 1) chooses one.
local function meshes(name: string, pick: number?): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		return nil
	end
	local count = assets:GetAttribute(name)
	if type(count) == "number" then
		name ..= "_" .. (1 + math.floor((pick or 0) * count) % count)
	end
	return assets:FindFirstChild(name)
end

-- Clones every mesh of a model, with its CFrame relative to the model origin.
function ModelBuilder.meshes(
	name: string,
	scale: number?,
	pick: number?
): { { part: BasePart, offset: CFrame } }?
	local folder = meshes(name, pick)
	if not folder then
		return nil
	end
	local size = scale or 1
	local out = {}
	for _, source in folder:GetChildren() do
		local part = source:Clone() :: BasePart
		part.Size *= size
		local light = part:FindFirstChildOfClass("Attachment")
		if light and size ~= 1 then
			light.Position *= size
			local lamp = light:FindFirstChildOfClass("PointLight")
			if lamp then
				lamp.Range = math.min(60, lamp.Range * size)
			end
		end
		table.insert(
			out,
			{ part = part, offset = CFrame.new((source:GetAttribute("Center") :: Vector3) * size) }
		)
	end
	return out
end

-- Returns the part and its CFrame relative to the model origin.
function ModelBuilder.part(spec: any, options: Options?): (BasePart, CFrame)
	local opts: Options = options or {}
	local scale = opts.scale or 1
	local size = Vector3.new(spec.size[1], spec.size[2], spec.size[3]) * scale
	local offset = CFrame.new(Vector3.new(spec.pos[1], spec.pos[2], spec.pos[3]) * scale)
	local r = spec.rot
	if r then
		offset *= CFrame.fromEulerAnglesYXZ(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
	end

	local part: BasePart
	if spec.shape == "Ball" then
		local ball = Instance.new("Part")
		if math.abs(size.X - size.Y) < 0.01 and math.abs(size.Y - size.Z) < 0.01 then
			ball.Shape = Enum.PartType.Ball
			ball.Size = size
		else
			ball.Size = size * CORE
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Scale = Vector3.one / CORE
			mesh.Parent = ball
		end
		part = ball
	elseif spec.shape == "Cylinder" then
		-- Specs stand cylinders on Y; Roblox lays them along X.
		local cylinder = Instance.new("Part")
		cylinder.Shape = Enum.PartType.Cylinder
		cylinder.Size = Vector3.new(size.Y, size.X, size.Z)
		offset *= CFrame.Angles(0, 0, math.rad(90))
		part = cylinder
	elseif spec.shape == "Wedge" then
		part = Instance.new("WedgePart")
		part.Size = size
	else
		part = Instance.new("Part")
		part.Size = size
	end

	part.Name = spec.name
	part.Color = Color3.fromRGB(spec.color[1], spec.color[2], spec.color[3])
	part.Material = (Enum.Material :: any)[spec.material]
	if spec.material == "Neon" and spec.style ~= "cold" then
		-- Neon washes gold out to lemon; pull it back toward fire.
		part.Color = part.Color:Lerp(Color3.fromRGB(255, 96, 24), 0.8)
	end
	part.Reflectance = spec.shine or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = opts.anchored == true
	local solid = opts.collide == true and not SOFT[spec.style or ""]
	part.CanCollide = solid
	part.CanQuery = solid
	part.CanTouch = false
	part.Massless = not part.Anchored
	part.CastShadow = size.Magnitude > 1.2 and spec.material ~= "Neon"
	if spec.light then
		local light = Instance.new("PointLight")
		light.Color = part.Color
		light.Range = math.min(60, spec.light * scale)
		light.Brightness = 0.9
		light.Shadows = false
		light.Parent = part
	end
	return part, offset
end

-- Builds a whole anchored prop standing at `at`.
function ModelBuilder.prop(name: string, spec: any, at: CFrame, scale: number?): Model
	local model = Instance.new("Model")
	model.Name = name
	-- the spot decides the variant, so the world looks the same every time
	local pick = math.noise(at.X * 0.37 + 0.5, at.Z * 0.37 + 0.5) * 7 % 1
	local built = ModelBuilder.meshes(name, scale, pick)
	if built then
		for _, piece in built do
			piece.part.CFrame = at * piece.offset
			piece.part.Parent = model
		end
	else
		for _, partSpec in spec.parts do
			local part, offset =
				ModelBuilder.part(partSpec, { scale = scale, anchored = true, collide = true })
			part.CFrame = at * offset
			part.Parent = model
		end
	end
	model.WorldPivot = at
	return model
end

-- Dresses a rig in the ceramic body, replacing any earlier one, and hands it
-- the named weapons.
function ModelBuilder.dress(rig: Model, style: Figure.Style, weapons: { string }?)
	local old = rig:FindFirstChild("Body")
	if old then
		old:Destroy()
	end
	local body = Instance.new("Model")
	body.Name = "Body"
	local function put(limbName: string, part: BasePart, offset: CFrame)
		local limb = rig:FindFirstChild(limbName)
		if limb and limb:IsA("BasePart") then
			part.CFrame = limb.CFrame * offset
			local weld = Instance.new("Weld")
			weld.Part0 = limb
			weld.Part1 = part
			weld.C0 = offset
			weld.Parent = part
			part.Parent = body
		end
	end
	local parts = meshes("figure")
	if parts then
		for _, source in parts:GetChildren() do
			local limb, color = Figure.mesh(source.Name, style)
			if limb and color then
				local part = source:Clone() :: BasePart
				part.Color = Color3.fromRGB(color[1], color[2], color[3])
				part.Anchored, part.Massless = false, true
				local middle = source:GetAttribute("Center") :: Vector3
				local link = tonumber(string.match(limb, "^Tail(%d)$"))
				if link then
					-- hung straight for now; the client bends it link by link
					local hips, at = Figure.Hips, Figure.Tail[link]
					local joint = Vector3.new(at[1] - hips[1], at[2] - hips[2], at[3] - hips[3])
					put("LowerTorso", part, CFrame.new(joint + middle))
					part:SetAttribute("Link", link)
				else
					put(limb, part, CFrame.new(middle))
				end
			end
		end
	else
		for _, piece in Figure.pieces(style) do
			local part, offset = ModelBuilder.part(piece)
			put(piece.limb, part, offset)
		end
	end
	local armoury = meshes("arms")
	for _, weapon in weapons or {} do
		local shapes = Arms[weapon] or {}
		if armoury and shapes[1] then
			for _, source in armoury:GetChildren() do
				if string.split(source.Name, ".")[1] == weapon then
					local part = source:Clone() :: BasePart
					part.Anchored, part.Massless = false, true
					put(shapes[1].limb, part, CFrame.new(source:GetAttribute("Center") :: Vector3))
				end
			end
		else
			for _, piece in shapes do
				local part, offset = ModelBuilder.part(piece)
				put(piece.limb, part, offset)
			end
		end
	end
	for _, child in rig:GetChildren() do
		if child:IsA("BasePart") then
			child.Transparency = 1
			child.CastShadow = false
			for _, decal in child:GetChildren() do
				if decal:IsA("Decal") then
					decal:Destroy()
				end
			end
		elseif child:IsA("Accessory") or child:IsA("Clothing") then
			child:Destroy()
		end
	end
	body.Parent = rig
	CollectionService:AddTag(body, "Tailed")
end

return ModelBuilder
