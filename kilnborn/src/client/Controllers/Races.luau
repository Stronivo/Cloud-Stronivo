--!strict
-- Osier's Line as the racer sees it: rings of kite cane, the clock, the medal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local WorldDef = require(ReplicatedStorage:WaitForChild("Shared").WorldDef)
local Kit = require(script.Parent.Parent.UI.Kit)
local Net = require(script.Parent.Parent.Net)
local Sound = require(script.Parent.Parent.Sound)

local Races = {}
local Course = WorldDef.Course
local RADIUS, STAVES = 15.5, 28
local CANE, LIT, DONE =
	Color3.fromRGB(176, 132, 82), Color3.fromRGB(255, 176, 66), Color3.fromRGB(120, 168, 140)
local MEDAL = {
	Gold = Color3.fromRGB(214, 156, 40),
	Silver = Color3.fromRGB(142, 146, 154),
	Copper = Color3.fromRGB(178, 98, 58),
}

type Ring = { model: Model, staves: { BasePart }, light: PointLight, at: Vector3 }
local rings: { Ring } = {}

local function clock(seconds: number): string
	return string.format("%d:%05.2f", seconds // 60, seconds % 60)
end

local function hoop(i: number): Ring
	local spot = Course.rings[i]
	local at = Vector3.new(spot[1], spot[2], spot[3])
	local before, after = Course.rings[math.max(1, i - 1)], Course.rings[math.min(#Course.rings, i + 1)]
	local along = Vector3.new(after[1] - before[1], (after[2] - before[2]) * 0.6, after[3] - before[3]).Unit
	local face = CFrame.lookAlong(at, along)
	local model = Instance.new("Model")
	model.Name = "Ring" .. i
	local staves = {}
	for k = 1, STAVES do
		local a = k / STAVES * math.pi * 2
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow =
			true, false, false, false, false
		part.Size = Vector3.new(0.8, math.pi * 2 * RADIUS / STAVES + 0.5, 0.8)
		part.CFrame = face
			* CFrame.Angles(0, 0, a)
			* CFrame.new(RADIUS, 0, 0)
			* CFrame.Angles(0, 0, 0.04 * (-1) ^ k)
		part.Material, part.Color = Enum.Material.Wood, CANE
		part.Parent = model
		staves[k] = part
		if k % 4 == 0 then -- strips of silk that show the wind
			local silk = part:Clone()
			silk.Size = Vector3.new(0.1, 0.9, 3.4)
			silk.CFrame = face
				* CFrame.Angles(0, 0, a)
				* CFrame.new(RADIUS + 0.2, 0, 1.8)
				* CFrame.Angles(0, 0.2, 0)
			silk.Material, silk.Color = Enum.Material.Fabric, Color3.fromRGB(196, 74, 44)
			silk.Parent = model
		end
	end
	local lamp = Instance.new("Attachment")
	lamp.Parent = staves[1]
	lamp.WorldPosition = at
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = LIT, 50, 0, false
	light.Parent = lamp
	model.Parent = workspace
	return { model = model, staves = staves, light = light, at = at }
end

local function paint(next: number)
	for i, ring in rings do
		local lit = i == next
		for _, stave in ring.staves do
			stave.Color = if lit then LIT elseif i < next then DONE else CANE
			stave.Material = if lit then Enum.Material.Neon else Enum.Material.Wood
			stave.Transparency = if i < next then 0.6 else 0
		end
		ring.light.Brightness = if lit then 2 else 0
	end
end

local function clear()
	for _, ring in rings do
		ring.model:Destroy()
	end
	table.clear(rings)
end

function Races.start()
	local gui, root = Kit.screen("Race", 6)
	gui.Enabled = false
	local card = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.fromOffset(250, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Kit.Paper,
		BackgroundTransparency = 0.06,
		Parent = root,
	}, { Kit.round(6), Kit.pad(16, 8), Kit.list(0) })
	local function line(order: number, size: number, font: Font): TextLabel
		return Kit.text({
			LayoutOrder = order,
			TextSize = size,
			FontFace = font,
			TextXAlignment = Enum.TextXAlignment.Center,
			Size = UDim2.new(1, 0, 0, size + 8),
			Parent = card,
		})
	end
	local head, time, foot = line(1, 15, Kit.Strong), line(2, 36, Kit.Title), line(3, 14, Kit.Body)

	-- points at a ring that is out of view
	local spot = Kit.make("BillboardGui", {
		Size = UDim2.fromOffset(120, 44),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Enabled = false,
		Parent = gui.Parent,
	})
	local gapText = Kit.text({
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Color3.fromRGB(255, 220, 150),
		TextStrokeColor3 = Kit.Ink,
		TextStrokeTransparency = 0.3,
		FontFace = Kit.Strong,
		Parent = spot,
	})

	local began: number? = nil
	local shown, running, turn = 0, false, 0
	Net.on("Race", function(run: any)
		turn += 1
		if not run then
			running = false
			gui.Enabled, spot.Enabled = false, false
			clear()
			return
		end
		gui.Enabled = true
		if run.time then
			running = false
			spot.Enabled = false
			head.Text = if run.medal then run.medal else "Through every ring"
			head.TextColor3 = if run.medal then (MEDAL :: any)[run.medal] else Kit.Rust
			time.Text = clock(run.time)
			foot.Text = if run.record then "Your best yet" else `Your best {clock(run.best)}`
			Sound.play("level", { volume = 0.9, ui = true })
			paint(#rings + 1)
			local mine = turn
			task.delay(6, function()
				if turn == mine then
					gui.Enabled = false
					clear()
				end
			end)
			return
		end
		if #rings == 0 then
			for i in Course.rings do
				rings[i] = hoop(i)
			end
		end
		if run.next ~= shown and run.next > 1 then
			Sound.play("loot", { volume = 0.9, pitch = 0.9 + run.next * 0.04, ui = true })
			local passed = rings[run.next - 1]
			for _, stave in passed.staves do
				TweenService:Create(stave, TweenInfo.new(0.5), { Transparency = 0.6 }):Play()
			end
		end
		shown, running = run.next, true
		-- the server keeps the time; this only counts along
		began = if run.next == 1 then nil else began or os.clock()
		head.TextColor3 = Kit.Rust
		foot.Text = if run.best
			then `Your best {clock(run.best)}`
			else `{Course.medals[1].name} under {Course.medals[1].time} s`
		paint(run.next)
		spot.Adornee = rings[run.next].staves[1]
		spot.StudsOffsetWorldSpace = rings[run.next].at - rings[run.next].staves[1].Position
		spot.Enabled = true
	end)
	while true do
		task.wait(0.03)
		if running then
			head.Text = if shown == 1 then "Fly to the first ring" else `Ring {shown} of {#Course.rings}`
			time.Text = clock(if began then os.clock() - began else 0)
			local ring = rings[shown]
			if ring then
				gapText.Text =
					`◆\n{math.floor((workspace.CurrentCamera.CFrame.Position - ring.at).Magnitude)}`
			end
		end
	end
end

return Races
