--!strict
-- Moves the tails of everyone nearby: a slow sway at rest, streaming out behind
-- in a run, lagging in a turn. Looks only, so it stays on this client.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Figure = require(ReplicatedStorage:WaitForChild("Shared").Figure)

local Tails = {}
local REACH = 160
local LINKS = #Figure.Tail
-- where each link hangs, from the middle of the lower torso
local JOINTS: { Vector3 } = {}
for link, at in Figure.Tail do
	local hips = Figure.Hips
	JOINTS[link] = Vector3.new(at[1] - hips[1], at[2] - hips[2], at[3] - hips[3])
end

type Tail = {
	root: BasePart,
	welds: { { link: number, weld: Weld, middle: CFrame } },
	seed: number,
	run: number, -- 0 standing to 1 running
	turn: number, -- how far the tail trails behind a turn
	facing: Vector3,
}
local tails: { [Instance]: Tail } = {}

local function add(body: Instance)
	local rig = body.Parent
	local root = rig and rig:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local tail: Tail = {
		root = root,
		welds = {},
		seed = math.random() * 40,
		run = 0,
		turn = 0,
		facing = root.CFrame.LookVector,
	}
	local function hang(part: Instance)
		local link = part:GetAttribute("Link")
		local weld = part:FindFirstChildOfClass("Weld")
		if type(link) == "number" and weld then
			local middle = weld.C0.Position - JOINTS[link]
			table.insert(tail.welds, { link = link, weld = weld, middle = CFrame.new(middle) })
		end
	end
	for _, part in body:GetChildren() do
		hang(part)
	end
	-- streamed bodies arrive a part at a time
	body.ChildAdded:Connect(function(part)
		task.defer(hang, part)
	end)
	tails[body] = tail
end

local function move(tail: Tail, now: number, dt: number)
	local root = tail.root
	local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local ease = 1 - math.exp(-dt * 5)
	tail.run += (math.clamp(speed / 22, 0, 1) - tail.run) * ease
	local facing = root.CFrame.LookVector
	local swing = tail.facing:Cross(facing).Y / math.max(dt, 1 / 240)
	tail.facing = facing
	tail.turn += (math.clamp(swing * 0.03, -0.16, 0.16) - tail.turn) * ease

	local t = now + tail.seed
	local pace = 1.3 + tail.run * 5
	local frames: { CFrame } = {}
	local frame = CFrame.new(JOINTS[1])
	for link = 1, LINKS do
		if link > 1 then
			frame *= CFrame.new(JOINTS[link] - JOINTS[link - 1])
		end
		local late = link * 0.55
		local lift = (if link < 4 then -0.16 else 0.03) * tail.run
		frame *= CFrame.Angles(
			lift + math.sin(t * 0.9 - late) * 0.035,
			-tail.turn + math.sin(t * pace - late) * (0.075 + 0.03 * tail.run),
			0
		)
		frames[link] = frame
	end
	for _, piece in tail.welds do
		piece.weld.C0 = frames[piece.link] * piece.middle
	end
end

function Tails.start()
	CollectionService:GetInstanceAddedSignal("Tailed"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Tailed"):Connect(function(body)
		tails[body] = nil
	end)
	for _, body in CollectionService:GetTagged("Tailed") do
		add(body)
	end
	RunService.PreRender:Connect(function(dt)
		local eye, now = workspace.CurrentCamera.CFrame.Position, os.clock()
		for _, tail in tails do
			if (tail.root.Position - eye).Magnitude < REACH then
				move(tail, now, dt)
			end
		end
	end)
end

return Tails
