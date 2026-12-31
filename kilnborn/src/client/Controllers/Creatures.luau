--!strict
-- Draws creatures around the invisible roots the server moves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Defs = require(Shared.Creatures)
local ModelBuilder = require(Shared.ModelBuilder)
local Models = require(Shared.Models)
local Riding = require(Shared.Util.Riding)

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
	satAt: number?, -- a boss that gave up
	seated: number, -- 1 when a companion sits on the ground
	folded: number, -- 1 when wings rest
	tucked: number, -- 1 when they are swept back in a dive
}

local Kit = require(script.Parent.Parent.UI.Kit)
local Mounts = require(script.Parent.Mounts)
local Quality = require(script.Parent.Parent.Quality)

local Creatures = {}
local DRAW, DRAW_LIGHT = 380, 210
local views: { [Instance]: View } = {}
local holder: Folder

-- Mounts are drawn under their riders, from the rider's own position.
type Steed = {
	view: View,
	character: Model,
	below: CFrame,
	came: number,
	tips: { { part: BasePart, trail: Trail, offset: Vector3 } },
}
local steeds: { [Player]: Steed } = {}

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
	label.FontFace = Kit.Strong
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

local function build(kind: string, at: CFrame): (Model, { Piece })
	local model = Instance.new("Model")
	model.Name = kind
	local pieces: { Piece } = {}
	local function put(part: BasePart, offset: CFrame, spec: any?)
		local hinge = spec and spec.hinge
		part.CFrame = at * offset
		part.Parent = model
		table.insert(pieces, {
			part = part,
			offset = offset,
			hinge = if hinge then Vector3.new(hinge[1], hinge[2], hinge[3]) else nil,
			anim = if spec then spec.anim else nil,
			side = if spec then spec.side or 1 else 1,
			phase = if spec then spec.phase or 0 else 0,
		})
	end
	local specs: { [string]: any } = {}
	for _, spec in Models.Creatures[kind].parts do
		specs[spec.name] = spec
	end
	local meshes = ModelBuilder.meshes(kind)
	if meshes then
		for _, piece in meshes do
			local rides = piece.part:GetAttribute("Rides") :: string?
			put(piece.part, piece.offset, specs[rides or piece.part.Name])
		end
	else
		for _, spec in specs do
			local part, offset = ModelBuilder.part(spec, { anchored = true })
			put(part, offset, spec)
		end
	end
	return model, pieces
end

local function add(root: Instance)
	local kind = root:GetAttribute("Kind")
	if not root:IsA("BasePart") or type(kind) ~= "string" or views[root] then
		return
	end
	local model, pieces = build(kind, root.CFrame)
	local bar: BillboardGui?, fill: Frame? = nil, nil
	if Defs[kind] then
		bar, fill = healthBar(kind, root)
	end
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
		satAt = nil,
		seated = 0,
		folded = 0,
		tucked = 0,
	}
	views[root] = view
	root:GetAttributeChangedSignal("State"):Connect(function()
		local state = root:GetAttribute("State")
		if state == "attack" or state == "windup" then
			view.swing = if state == "attack" then 1 else 0.5
		elseif state == "dead" then
			view.diedAt = os.clock()
		elseif state == "yield" then
			view.satAt = os.clock()
			for _, piece in pieces do
				local lamp = piece.part:FindFirstChildWhichIsA("PointLight", true)
				if lamp then
					TweenService:Create(lamp, TweenInfo.new(4), { Brightness = lamp.Brightness * 0.35 })
						:Play()
				end
			end
		end
	end)
	root:GetAttributeChangedSignal("Hp"):Connect(function()
		if bar and fill then
			local ratio = (root:GetAttribute("Hp") or 0) / Defs[kind].hp
			bar.Enabled = ratio < 1 and ratio > 0
			fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
		end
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
	local sat = if view.satAt then math.clamp((os.clock() - view.satAt) / 2.6, 0, 1) else 0
	if sat > 0 then
		-- down onto the ground, legs out, hands in the lap, head low
		local ease = sat * sat * (3 - 2 * sat)
		if anim == "leg" then
			turn = CFrame.Angles(ease * 1.45, 0, 0)
		elseif anim == "claw" then
			turn = CFrame.Angles(ease * 0.75, 0, piece.side * ease * -0.16)
		elseif anim == "head" then
			turn = CFrame.Angles(ease * -0.42 + wave * 0.012, 0, 0)
		end
	elseif view.seated > 0 then
		if anim == "leg" then
			turn = CFrame.Angles(view.seated * 1.4, piece.side * -0.25 * view.seated, 0)
		elseif anim == "claw" then
			turn = CFrame.Angles(view.seated * 0.7, 0, 0)
		elseif anim == "head" then
			turn = CFrame.Angles(wave * 0.04, math.sin(view.clock * 0.9) * 0.25 * view.seated, 0)
		end
	elseif anim == "wing" then
		turn = CFrame.Angles(
			0,
			0,
			piece.side
				* (0.12 + wave * (0.42 + stride * 0.22) * (1 - view.folded * 0.88) * (1 - view.tucked * 0.92))
		) * CFrame.Angles(0, piece.side * -0.75 * view.tucked, 0)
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

-- Companions sit down, and ride in the arms of whoever carries them.
function Creatures.settle(view: View, dt: number): CFrame
	local state, owner = view.root:GetAttribute("State"), view.root:GetAttribute("Owner")
	local down = state == "sit" or state == "carried"
	view.seated += ((if down then 1 else 0) - view.seated) * math.min(1, dt * 6)
	if view.seated < 0.01 then
		view.seated = 0
	end
	if state == "carried" and type(owner) == "number" then
		local player = Players:GetPlayerByUserId(owner)
		local body = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") then
			-- on the right arm, against the shoulder, looking ahead
			view.at = body.CFrame
				* CFrame.new(1.05, 0.55, -0.75)
				* CFrame.Angles(0.08, math.rad(24), math.rad(-7))
			return view.at
		end
	end
	local hop = math.abs(math.sin(view.clock * math.pi * 2)) * math.clamp(view.speed / 12, 0, 1) * 0.16
	return view.at * CFrame.new(0, hop - view.seated * Models.Creatures[view.kind].ground * 0.42, 0)
end

-- Draws a body around any root part that carries a Kind.
function Creatures.adopt(root: BasePart)
	add(root)
end

function Creatures.forget(root: BasePart)
	drop(root)
end

function Creatures.bodyOf(root: BasePart): Model?
	local view = views[root]
	return if view then view.model else nil
end

local function draw(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local far = if Quality.light then DRAW_LIGHT else DRAW
	local parts, frames = {}, {}
	for root, view in views do
		if (root :: BasePart).Position ~= view.at.Position and (eye - view.at.Position).Magnitude > far then
			view.at = (root :: BasePart).CFrame
			continue
		end
		if (eye - view.at.Position).Magnitude > far then
			continue
		end
		local before = view.at.Position
		view.at = view.at:Lerp((root :: BasePart).CFrame, 1 - math.exp(-9 * dt))
		local moved = (view.at.Position - before).Magnitude / math.max(dt, 0.001)
		view.speed += (moved - view.speed) * math.min(1, dt * 8)
		local resting = if root:GetAttribute("State") == "settle" then 1 else 0
		view.folded += (resting - view.folded) * math.min(1, dt * 3)
		local def = Defs[view.kind]
		local rate = if def and def.realm == "air"
			then 1.1 + view.speed * 0.02
			elseif def then 0.35 + view.speed * 0.09
			else 0.3 + view.speed * 0.2 -- short legs
		view.clock += dt * rate
		view.swing = math.max(0, view.swing - dt * 2.4)
		local at = view.at
		if not def then
			at = Creatures.settle(view, dt)
		end
		if view.satAt then
			local t = math.clamp((os.clock() - view.satAt) / 2.6, 0, 1)
			at *= CFrame.new(0, -t * t * Models.Creatures[view.kind].ground * 0.68, 0)
		elseif view.diedAt then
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
	for player, steed in steeds do
		local view = steed.view
		local rider = steed.character:FindFirstChild("HumanoidRootPart")
		if not rider or not rider:IsA("BasePart") then
			continue
		end
		-- it trots in from behind when called
		local late = math.clamp(1 - (os.clock() - steed.came) / 0.45, 0, 1)
		local dip = if player == Players.LocalPlayer then Mounts.dip else 0
		local at = rider.CFrame * steed.below * CFrame.new(0, -dip, late * late * 22)
		view.speed += (rider.AssemblyLinearVelocity.Magnitude - view.speed) * math.min(1, dt * 8)
		local aloft = steed.character:GetAttribute("MountMode") == "air"
		view.folded += ((if aloft then 0 else 1) - view.folded) * math.min(1, dt * 5)
		local velocity = rider.AssemblyLinearVelocity
		local diving = aloft and velocity.Magnitude > 24 and velocity.Y < -0.42 * velocity.Magnitude
		view.tucked += ((if diving then 1 else 0) - view.tucked) * math.min(1, dt * 4)
		local flies = aloft and Defs[view.kind].realm == "air"
		view.clock += dt * (if flies then 1.2 + view.speed * 0.012 else 0.35 + view.speed * 0.07)
		view.at = at
		for _, piece in view.pieces do
			table.insert(parts, piece.part)
			table.insert(frames, at * pose(view, piece))
		end
		for _, tip in steed.tips do
			tip.trail.Enabled = aloft and view.speed > 44
			table.insert(parts, tip.part)
			table.insert(frames, at * CFrame.new(tip.offset * Vector3.new(1 - view.tucked * 0.3, 1, 1)))
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function unsaddle(player: Player)
	local steed = steeds[player]
	if steed then
		steeds[player] = nil
		for _, tip in steed.tips do
			tip.part:Destroy()
		end
		steed.view.model:Destroy()
	end
end

-- Thin lines of air behind the wings; a ribbon for whoever flew Osier's Line.
local function wingTips(
	player: Player,
	pieces: { Piece }
): { { part: BasePart, trail: Trail, offset: Vector3 } }
	local span, back = 0, 0
	for _, piece in pieces do
		if piece.anim == "wing" then
			local reach = math.abs(piece.offset.Position.X) + piece.part.Size.X / 2
			if reach > span then
				span, back = reach, piece.offset.Position.Z + piece.part.Size.Z * 0.2
			end
		end
	end
	local tips = {}
	if span == 0 then
		return tips
	end
	local ribbon = player:GetAttribute("Ribbon") == true
	for _, side in { -1, 1 } do
		local part = Instance.new("Part")
		part.Name = "WingTip"
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Transparency, part.Size = 1, Vector3.one * 0.2
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(0, 0.16, 0), Vector3.new(0, -0.16, 0)
		a.Parent, b.Parent = part, part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a, b
		trail.Lifetime = if ribbon then 2.2 else 0.7
		trail.LightEmission, trail.LightInfluence = 0.4, 0.4
		trail.Color = ColorSequence.new(
			if ribbon then Color3.fromRGB(240, 178, 74) else Color3.fromRGB(246, 244, 236),
			if ribbon then Color3.fromRGB(196, 74, 44) else Color3.fromRGB(226, 238, 244)
		)
		trail.Transparency = NumberSequence.new(if ribbon then 0.15 else 0.6, 1)
		trail.WidthScale = NumberSequence.new(if ribbon then 2.4 else 1, 0)
		trail.Enabled = false
		trail.Parent = part
		part.Parent = holder
		table.insert(
			tips,
			{ part = part, trail = trail, offset = Vector3.new(side * span * 0.92, 0.6, back) }
		)
	end
	return tips
end

local function saddle(player: Player, character: Model)
	unsaddle(player)
	local kind = character:GetAttribute("Mount")
	if type(kind) ~= "string" then
		return
	end
	local above = Riding.perch(kind)
	local start = character:GetPivot()
	local model, pieces = build(kind, start)
	model.Parent = holder
	steeds[player] = {
		character = character,
		below = CFrame.new(0, -above, 0),
		came = os.clock(),
		tips = wingTips(player, pieces),
		view = {
			root = pieces[1].part,
			kind = kind,
			model = model,
			pieces = pieces,
			at = start,
			speed = 0,
			clock = 0,
			swing = 0,
			diedAt = nil,
			satAt = nil,
			seated = 0,
			folded = 1,
			tucked = 0,
		},
	}
end

local function watchRider(player: Player)
	local function follow(character: Model)
		character:GetAttributeChangedSignal("Mount"):Connect(function()
			saddle(player, character)
		end)
		saddle(player, character)
	end
	player.CharacterAdded:Connect(follow)
	player.CharacterRemoving:Connect(function()
		unsaddle(player)
	end)
	if player.Character then
		follow(player.Character)
	end
end

function Creatures.start()
	holder = Instance.new("Folder")
	holder.Name = "CreatureBodies"
	holder.Parent = workspace
	local roots = workspace:WaitForChild("Creatures")
	local assets = ReplicatedStorage:WaitForChild("Assets")
	if not assets:GetAttribute("Ready") then
		assets:GetAttributeChangedSignal("Ready"):Wait()
	end
	roots.ChildAdded:Connect(add)
	roots.ChildRemoved:Connect(drop)
	for _, root in roots:GetChildren() do
		add(root)
	end
	Players.PlayerAdded:Connect(watchRider)
	Players.PlayerRemoving:Connect(unsaddle)
	for _, player in Players:GetPlayers() do
		watchRider(player)
	end
	RunService.PreRender:Connect(draw)
end

return Creatures
