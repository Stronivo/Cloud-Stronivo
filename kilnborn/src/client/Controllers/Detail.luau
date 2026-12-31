--!strict
-- Swaps models for their light twins: everything on a weak machine, and on any
-- machine what is too far away to tell. Also puts away what a phone can do without.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stats = game:GetService("Stats")

local Now = require(script.Parent.Parent.Now)
local Quality = require(script.Parent.Parent.Quality)

local Detail = {
	swapped = 0,
	settled = false, -- a whole round went by with nothing left to change
}
local SLICE = 0.0025 -- seconds of a frame spent on looking around
local WARM_STILL, WARM_LIMIT = 2.5, 40 -- seconds
local SWAPS = 24 -- meshes changed in one frame at most
-- what grows wild, and how far it is drawn on a weak machine
local SMALL = {
	meadow = 95,
	fern = 150,
	lanternbush = 190,
	broadleaf = 240,
	lampbud = 170,
	reedclump = 170,
	glassshard = 200,
	spirebloom = 200,
	fallrock = 420,
	slagrock = 420,
	saltfan = 420,
	mossoak = 540,
	papertree = 540,
	papertree2 = 540,
	lampcap = 640,
	greatmoss = 760,
}

type Entry = {
	part: MeshPart,
	full: MeshPart,
	lite: MeshPart,
	light: boolean,
	near: number,
	reach: number?,
	gone: boolean,
}
local entries: { [Instance]: Entry } = {}
local order: { Entry } = {}
local assets: Instance, lights: Instance
local CALM = 15 -- seconds after everything has come in before slowness counts
local calmFrom = math.huge

local function add(part: Instance)
	if entries[part] or not part:IsA("MeshPart") or not part:IsDescendantOf(workspace) then
		return
	end
	local model = part:GetAttribute("Model")
	local full = type(model) == "string" and assets:FindFirstChild(model)
	local lite = type(model) == "string" and lights:FindFirstChild(model)
	local a, b = full and full:FindFirstChild(part.Name), lite and lite:FindFirstChild(part.Name)
	if not a or not b or not a:IsA("MeshPart") or not b:IsA("MeshPart") then
		return
	end
	local world = workspace:FindFirstChild("World")
	local wild = world and world:FindFirstChild("Wild")
	local base = string.match(model :: string, "^[^_]+") :: string
	local entry: Entry = {
		part = part,
		full = a,
		lite = b,
		light = part.MeshContent == b.MeshContent, -- it may have been here before
		-- up close every edge counts; a big thing is close for longer
		near = 46 + part.Size.Magnitude * 3.2,
		-- woods on the islands in the air are landmarks and always stay
		reach = if wild and part:IsDescendantOf(wild) then (SMALL :: any)[base] else nil,
		gone = false,
	}
	entries[part] = entry
	table.insert(order, entry)
end

local function swap(entry: Entry, light: boolean): boolean
	entry.light = light
	local from = if light then entry.lite else entry.full
	local ok = pcall(function()
		local size = entry.part.Size
		entry.part:ApplyMesh(from)
		entry.part.Size = size
	end)
	Detail.swapped += if ok then 1 else 0
	return ok
end

-- Shine, blur and shadows are what a weak machine misses least.
local before: { [Instance]: boolean } = {}
local function dress(light: boolean)
	for _, name in { "Rays", "Focus" } do
		local effect = Lighting:FindFirstChild(name)
		if effect and effect:IsA("PostEffect") then
			if before[effect] == nil then
				before[effect] = effect.Enabled
			end
			effect.Enabled = before[effect] and not light
		end
	end
	Lighting.GlobalShadows = not light -- the grass is not ours to switch: scripts may not
end

-- A mesh that was never drawn takes a while to arrive, and until then there is a
-- hole where it should be. So the light ones are first shown tiny and almost clear,
-- until the count of drawn triangles stands still: then they are all there. They
-- stay on a shelf out of sight, or the graphics card would forget them again.
local function warm()
	local shelf = Instance.new("Folder")
	shelf.Name = "Warming"
	local shown: { MeshPart } = {}
	for _, model in lights:GetChildren() do
		for _, source in model:GetChildren() do
			if source:IsA("MeshPart") then
				local part = source:Clone()
				part:ClearAllChildren()
				part:RemoveTag("Detail")
				part:RemoveTag("Skin")
				part.Size = Vector3.one * 0.05
				part.CanCollide, part.CanQuery, part.CastShadow = false, false, false
				part.Transparency = 0.98
				part.Parent = shelf
				table.insert(shown, part)
			end
		end
	end
	shelf.Parent = workspace
	local began = os.clock()
	local drawn, since = 0, began
	local frames: { CFrame } = table.create(#shown)
	while os.clock() - began < WARM_LIMIT and os.clock() - since < WARM_STILL do
		local view = workspace.CurrentCamera.CFrame
		for i in shown do
			frames[i] = view * CFrame.new((i % 32 - 16) * 0.09, (i // 32 - 12) * 0.09, -3)
		end
		workspace:BulkMoveTo(shown, frames, Enum.BulkMoveMode.FireCFrameChanged)
		local count = Stats.SceneTriangleCount
		if math.abs(count - drawn) > 400 then
			drawn, since = count, os.clock()
		end
		task.wait()
	end
	for _, part in shown do
		part.CFrame = CFrame.new(0, 3000, 0)
	end
	print(string.format("[Detail] %d light meshes ready in %.1fs", #shown, os.clock() - began))
end

function Detail.start()
	assets, lights = ReplicatedStorage:WaitForChild("Assets"), ReplicatedStorage:WaitForChild("Light")
	Quality.start(function()
		-- loading always stutters, on any machine; that says nothing about it
		if Now.still or Now.inYard() then
			calmFrom = math.max(calmFrom, os.clock() + CALM)
		end
		return os.clock() > calmFrom
	end)
	Quality.watch(dress)
	while not lights:GetAttribute("Ready") do
		task.wait(0.25)
	end
	warm()
	calmFrom = os.clock() + CALM
	CollectionService:GetInstanceAddedSignal("Detail"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Detail"):Connect(function(part)
		local entry = entries[part]
		if entry then
			entries[part] = nil
			entry.gone = true
		end
	end)
	for i, part in CollectionService:GetTagged("Detail") do
		add(part)
		if i % 400 == 0 then
			task.wait()
		end
	end

	local at, quiet = 0, 0
	while true do
		task.wait()
		local camera = workspace.CurrentCamera
		if not camera or #order == 0 then
			continue
		end
		local eye, weak = camera.CFrame.Position, Quality.light
		-- behind the loading screen there is nothing to stutter
		local hidden = Now.still
		local limit, swaps =
			os.clock() + (if hidden then 0.012 elseif Detail.settled then SLICE * 0.3 else SLICE), 0
		for _ = 1, #order do
			at = at % #order + 1
			local entry = order[at]
			if not entry then
				break
			elseif entry.gone then
				-- the last one takes the empty place
				order[at] = order[#order]
				order[#order] = nil
				at -= 1
				if #order == 0 then
					break
				end
				continue
			end
			local gap = (entry.part.Position - eye).Magnitude
			-- a little slack, so that nothing flickers on the line
			local light = weak or gap > entry.near * (if entry.light then 0.9 else 1.1)
			if light ~= entry.light then
				swap(entry, light)
				swaps += 1
				quiet = 0
			else
				quiet += 1
			end
			local reach = entry.reach
			if reach then
				local hide = weak and gap > reach
				local clear = if hide then 1 else 0
				-- 1 and 0 only: whoever fades a plant for picking uses values between
				local shown = entry.part.LocalTransparencyModifier
				if
					shown ~= clear
					and (shown == 0 or shown == 1)
					and (hide or entry.part:GetAttribute("Hid"))
				then
					entry.part.LocalTransparencyModifier = clear
					entry.part:SetAttribute("Hid", hide or nil)
				end
			end
			if swaps >= (if hidden then SWAPS * 8 else SWAPS) or os.clock() > limit then
				break
			end
		end
		Detail.settled = quiet >= #order
	end
end

return Detail
