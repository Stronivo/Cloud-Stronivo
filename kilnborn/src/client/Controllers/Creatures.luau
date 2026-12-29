--!strict
-- Draws creatures around the invisible roots the server moves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Defs = require(Shared.Creatures)
local ModelBuilder = require(Shared.ModelBuilder)
local Models = require(Shared.Models)

type Piece = { part: BasePart, offset: CFrame, hinge: Vector3?, anim: string?, side: number, phase: number }
type View = {
	root: BasePart,
	kind: string,
	model: Model,
	pieces: { Piece },
	at: CFrame,
	speed: number,
	clock: number,
	swing: number,
	diedAt: number?,
	bar: BillboardGui,
	fill: Frame,
}

local Creatures = {}
local DRAW = 380
local views: { [Instance]: View } = {}
local holder: Folder

local function healthBar(kind: string, parent: BasePart): (BillboardGui, Frame)
	local def = Defs[kind]
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(if def.boss then 220 else 96, 30)
	gui.StudsOffsetWorldSpace = Vector3.new(0, def.radius * 1.3 + 2, 0)
	gui.MaxDistance = if def.boss then 260 else 90
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 16)
	label.BackgroundTransparency = 1
	label.FontFace = Font.fromName("Alegreya", Enum.FontWeight.Bold)
	label.TextSize = if def.boss then 20 else 15
	label.TextColor3 = Color3.fromRGB(248, 238, 218)
	label.TextStrokeTransparency = 0.5
	label.Text = def.name
	label.Parent = gui
	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(0, 20)
	track.Size = UDim2.new(1, 0, 0, 6)
	track.BackgroundColor3 = Color3.fromRGB(38, 32, 36)
	track.BorderSizePixel = 0
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	track.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(206, 84, 58)
	fill.BorderSizePixel = 0
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	fill.Parent = track
	gui.Parent = parent
	return gui, fill
end

local function add(root: Instance)
	local kind = root:GetAttribute("Kind")
	if not root:IsA("BasePart") or type(kind) ~= "string" or views[root] then
		return
	end
	local model = Instance.new("Model")
	model.Name = kind
	local pieces: { Piece } = {}
	for _, spec in Models.Creatures[kind].parts do
		local part, offset = ModelBuilder.part(spec, kind, { anchored = true })
		part.CFrame = root.CFrame * offset
		part.Parent = model
		table.insert(pieces, {
			part = part,
			offset = offset,
			hinge = if spec.hinge then Vector3.new(spec.hinge[1], spec.hinge[2], spec.hinge[3]) else nil,
			anim = spec.anim,
			side = spec.side or 1,
			phase = spec.phase or 0,
		})
	end
	local bar, fill = healthBar(kind, root)
	model.Parent = holder
	local view: View = {
		root = root,
		kind = kind,
		model = model,
		pieces = pieces,
		at = root.CFrame,
		speed = 0,
		clock = math.random() * 10,
		swing = 0,
		diedAt = nil,
		bar = bar,
		fill = fill,
	}
	views[root] = view
	root:GetAttributeChangedSignal("State"):Connect(function()
		local state = root:GetAttribute("State")
		if state == "attack" or state == "windup" then
			view.swing = if state == "attack" then 1 else 0.5
		elseif state == "dead" then
			view.diedAt = os.clock()
		end
	end)
	root:GetAttributeChangedSignal("Hp"):Connect(function()
		local ratio = (root:GetAttribute("Hp") or 0) / Defs[kind].hp
		bar.Enabled = ratio < 1 and ratio > 0
		fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
	end)
end

local function drop(root: Instance)
	local view = views[root]
	if view then
		views[root] = nil
		view.model:Destroy()
	end
end

local function pose(view: View, piece: Piece): CFrame
	local anim = piece.anim
	if not anim or not piece.hinge then
		return piece.offset
	end
	local stride = math.clamp(view.speed / 14, 0, 1.4)
	local wave = math.sin((view.clock + piece.phase) * math.pi * 2)
	local turn = CFrame.identity
	if anim == "wing" then
		turn = CFrame.Angles(0, 0, piece.side * (0.12 + wave * (0.42 + stride * 0.22)))
	elseif anim == "leg" then
		turn = CFrame.Angles(wave * 0.7 * stride, 0, 0)
	elseif anim == "tail" then
		turn = CFrame.Angles(0, wave * 0.22, 0)
	elseif anim == "head" then
		turn = CFrame.Angles(wave * 0.05 - view.swing * 0.5, 0, 0)
	elseif anim == "fin" then
		turn = CFrame.Angles(0, 0, piece.side * wave * (0.12 + stride * 0.2))
	elseif anim == "claw" then
		turn = CFrame.Angles(wave * 0.08 + view.swing * 1.5, 0, 0)
	end
	return CFrame.new(piece.hinge) * turn * CFrame.new(-piece.hinge) * piece.offset
end

local function draw(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local parts, frames = {}, {}
	for root, view in views do
		if (root :: BasePart).Position ~= view.at.Position and (eye - view.at.Position).Magnitude > DRAW then
			view.at = (root :: BasePart).CFrame
			continue
		end
		if (eye - view.at.Position).Magnitude > DRAW then
			continue
		end
		local before = view.at.Position
		view.at = view.at:Lerp((root :: BasePart).CFrame, 1 - math.exp(-9 * dt))
		local moved = (view.at.Position - before).Magnitude / math.max(dt, 0.001)
		view.speed += (moved - view.speed) * math.min(1, dt * 8)
		local rate = if Defs[view.kind].realm == "air"
			then 1.1 + view.speed * 0.02
			else 0.35 + view.speed * 0.09
		view.clock += dt * rate
		view.swing = math.max(0, view.swing - dt * 2.4)
		local at = view.at
		if view.diedAt then
			-- fired clay does not bleed, it slumps
			local t = math.clamp((os.clock() - view.diedAt) / 1.4, 0, 1)
			at *= CFrame.new(0, -t * t * 3, 0) * CFrame.Angles(0, 0, t * 1.4)
			for _, piece in view.pieces do
				piece.part.Transparency = math.max(piece.part.Transparency, t)
			end
		end
		for _, piece in view.pieces do
			table.insert(parts, piece.part)
			table.insert(frames, at * pose(view, piece))
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Creatures.start()
	holder = Instance.new("Folder")
	holder.Name = "CreatureBodies"
	holder.Parent = workspace
	local roots = workspace:WaitForChild("Creatures")
	roots.ChildAdded:Connect(add)
	roots.ChildRemoved:Connect(drop)
	for _, root in roots:GetChildren() do
		add(root)
	end
	RunService.PreRender:Connect(draw)
end

return Creatures
