--!strict
-- Turns shape specs (Models.luau, Figure.luau) into parts. A mesh stored at
-- ReplicatedStorage.Assets.<model>.<part> is used instead of the plain shape.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelBuilder = {}

-- Ellipsoids are drawn by a sphere mesh on a smaller box, so they collide
-- close to their visible outline instead of at the corners.
local CORE = 0.74
local SOFT = { canopy = true, feather = true, sail = true, fan = true, fluff = true }

export type Options = { scale: number?, anchored: boolean?, collide: boolean? }

local function meshFor(model: string?, part: string): BasePart?
	local assets = model and ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(model :: string)
	local found = folder and folder:FindFirstChild(part)
	return if found and found:IsA("BasePart") then found else nil
end

-- Returns the part and its CFrame relative to the model origin.
function ModelBuilder.part(spec: any, model: string?, options: Options?): (BasePart, CFrame)
	local opts: Options = options or {}
	local scale = opts.scale or 1
	local size = Vector3.new(spec.size[1], spec.size[2], spec.size[3]) * scale
	local offset = CFrame.new(Vector3.new(spec.pos[1], spec.pos[2], spec.pos[3]) * scale)
	local r = spec.rot
	if r then
		offset *= CFrame.fromEulerAnglesYXZ(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
	end

	local part: BasePart
	local source = meshFor(model, spec.name)
	if source then
		part = source:Clone()
		part.Size = size
	elseif spec.shape == "Ball" then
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
	for _, partSpec in spec.parts do
		local part, offset =
			ModelBuilder.part(partSpec, name, { scale = scale, anchored = true, collide = true })
		part.CFrame = at * offset
		part.Parent = model
	end
	model.WorldPivot = at
	return model
end

-- Dresses a rig in the ceramic body, replacing any earlier one.
function ModelBuilder.dress(rig: Model, pieces: { any })
	local old = rig:FindFirstChild("Body")
	if old then
		old:Destroy()
	end
	local body = Instance.new("Model")
	body.Name = "Body"
	for _, piece in pieces do
		local limb = rig:FindFirstChild(piece.limb)
		if limb and limb:IsA("BasePart") then
			local part, offset = ModelBuilder.part(piece, "figure")
			part.CFrame = limb.CFrame * offset
			local weld = Instance.new("Weld")
			weld.Part0 = limb
			weld.Part1 = part
			weld.C0 = offset
			weld.Parent = part
			part.Parent = body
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
end

return ModelBuilder
