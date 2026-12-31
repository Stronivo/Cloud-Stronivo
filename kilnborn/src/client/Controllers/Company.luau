--!strict
-- Nib on this screen: its body on the way home and at home, how warm it is, the
-- crying in the wood, the rainy night of that walk, and evenings by the fire.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Dialogue = require(Shared.Dialogue)
local Items = require(Shared.Items)
local Journal = require(Shared.Util.Journal)
local Models = require(Shared.Models)
local Sky = require(Shared.Util.Sky)
local WorldDef = require(Shared.WorldDef)
local Creatures = require(script.Parent.Creatures)
local Kit = require(script.Parent.Parent.UI.Kit)
local Motes = require(script.Parent.Parent.Motes)
local Net = require(script.Parent.Parent.Net)
local Now = require(script.Parent.Parent.Now)
local Sound = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)

local Company = {}
local player = Players.LocalPlayer
local QUEST = "n_small"
local WALK = { hour = 21.6, weather = Sky.Kinds.rain } :: Now.Scene
local DUSK = { hour = 19.2, weather = Sky.Kinds.clear } :: Now.Scene
local EASE = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local WARM, WET = Color3.new(1, 1, 1), Color3.fromRGB(142, 156, 178)

local HOLD = "rbxassetid://507768375" -- the engine's own raised arm
local mine: BasePart? = nil

local function dampen(root: BasePart)
	local body = Creatures.bodyOf(root)
	local warmth = root:GetAttribute("Warmth")
	if body and type(warmth) == "number" then
		local tone = WET:Lerp(WARM, math.clamp(warmth / 70, 0, 1))
		for _, part in body:GetChildren() do
			if part:IsA("BasePart") and part.Name ~= "Eyes" then
				part.Color = tone
			end
		end
	end
end

local function meet(root: Instance)
	if not root:IsA("BasePart") or root:GetAttribute("Kind") ~= "nib" then
		return
	end
	Creatures.adopt(root)
	dampen(root)
	root:GetAttributeChangedSignal("Warmth"):Connect(function()
		dampen(root)
	end)
	local hold: AnimationTrack? = nil
	local function arms()
		if hold then
			hold:Stop(0.2)
			hold = nil
		end
		local owner = Players:GetPlayerByUserId(root:GetAttribute("Owner") or 0)
		-- whatever was in the hand is put away meanwhile
		local body = owner and owner.Character and owner.Character:FindFirstChild("Body")
		for _, piece in if body then body:GetChildren() else {} do
			local item = Items[string.split(piece.Name, ".")[1]]
			if item and item.kind == "weapon" and piece:IsA("BasePart") then
				piece.LocalTransparencyModifier = if root:GetAttribute("State") == "carried" then 1 else 0
			end
		end
		local humanoid = owner and owner.Character and owner.Character:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if root:GetAttribute("State") == "carried" and animator then
			local animation = Instance.new("Animation")
			animation.AnimationId = HOLD
			local track = animator:LoadAnimation(animation)
			track.Priority, track.Looped = Enum.AnimationPriority.Action, true
			track:Play(0.2)
			hold = track
		end
	end
	root:GetAttributeChangedSignal("State"):Connect(arms)
	root.Destroying:Connect(function()
		if hold then
			hold:Stop(0.2)
		end
	end)
	local own = root:GetAttribute("Owner") == player.UserId
	local prompt = root:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Enabled = own -- nobody else's to carry
	end
	if own then
		mine = root
	end
end

local function part(root: Instance)
	if root:IsA("BasePart") then
		Creatures.forget(root)
	end
	if root == mine then
		mine = nil
	end
end

-- At home it sits by the fire, for those who brought it there.
local resident: BasePart? = nil
local function live(home: boolean)
	local person = Dialogue.nib
	local site = WorldDef.site(person.site)
	local x, z = site.x + person.offset[1], site.z + person.offset[2]
	local prompt = workspace:FindFirstChild("nib")
	local ask = prompt and prompt:FindFirstChildOfClass("ProximityPrompt")
	if ask then
		ask.Enabled = home
	end
	if home and not resident then
		local at = Vector3.new(x, WorldDef.heightAt(x, z) + Models.Creatures.nib.ground, z)
		local last = WorldDef.Trail.fires[#WorldDef.Trail.fires]
		local root = Motes.box("NibAtHome", Vector3.one)
		root.CFrame = CFrame.lookAt(at, Vector3.new(last[1], at.Y, last[2]))
		root:SetAttribute("Kind", "nib")
		root:SetAttribute("State", "sit")
		resident = root
		Creatures.adopt(root)
	elseif not home and resident then
		Creatures.forget(resident)
		resident:Destroy()
		resident = nil
	end
end

function Company.start()
	local _, root = Kit.screen("Company", 7)
	local card = Kit.make("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -44),
		Size = UDim2.fromOffset(230, 44),
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Parent = root,
	})
	local label = Kit.text({
		Size = UDim2.new(1, 0, 0, 22),
		Text = "Nib",
		FontFace = Kit.Strong,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(252, 244, 228),
		TextStrokeColor3 = Kit.Ink,
		TextStrokeTransparency = 0.4,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = card,
	})
	local track = Kit.make("Frame", {
		Position = UDim2.new(0, 5, 0, 26),
		Size = UDim2.new(1, -10, 0, 10),
		BackgroundColor3 = Kit.Ink,
		BackgroundTransparency = 0.25,
		Parent = card,
	}, { Kit.round(5) })
	local fill = Kit.make("Frame", {
		Size = UDim2.fromScale(0.6, 1),
		BackgroundColor3 = Color3.fromRGB(255, 160, 74),
		Parent = track,
	}, { Kit.round(5) })

	local rise = Kit.button("Stand up", { size = UDim2.fromOffset(150, 46) }, function()
		Net.fire("StandUp")
	end)
	rise.AnchorPoint = Vector2.new(0.5, 1)
	rise.Position = UDim2.new(0.5, 0, 1, -30)
	rise.Visible = false
	rise.Parent = root
	player:GetAttributeChangedSignal("ByFire"):Connect(function()
		local sitting = player:GetAttribute("ByFire") == true
		rise.Visible = sitting
		if sitting then
			ContextActionService:BindActionAtPriority("RiseFromFire", function(_, state)
				if state == Enum.UserInputState.Begin then
					Net.fire("StandUp")
				end
				return Enum.ContextActionResult.Sink
			end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.X, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB)
		else
			ContextActionService:UnbindAction("RiseFromFire")
		end
	end)

	local folder = workspace:WaitForChild("Company")
	local assets = ReplicatedStorage:WaitForChild("Assets")
	while not assets:GetAttribute("Ready") or not workspace:FindFirstChild("CreatureBodies") do
		task.wait(0.3)
	end
	folder.ChildAdded:Connect(function(child)
		task.defer(meet, child)
	end)
	folder.ChildRemoved:Connect(part)
	for _, child in folder:GetChildren() do
		meet(child)
	end

	local nextSob, scene = 0, ""
	while true do
		task.wait(0.15)
		local profile = Store.profile
		if not profile or Now.inYard() or Now.still then
			continue
		end
		local step = Journal.step(profile, QUEST)
		live(profile.done[QUEST] == true)

		-- the night of the walk belongs to whoever is walking
		local character = player.Character
		local here = if character then character:GetPivot().Position else Vector3.zero
		local want = if player:GetAttribute("ByFire")
			then "dusk"
			elseif
				step
				and WorldDef.regionAt(here.X, here.Z) == "paperwood"
				and (step.kind == "escort" or here.Z > 540)
			then "walk"
			else ""
		if want ~= scene then
			scene = want
			Now.show(
				if want == "walk" then WALK elseif want == "dusk" then DUSK else nil,
				if want == "" then 7 else 4
			)
		end

		-- crying: from the one shell, or from the child itself when it is alone
		local shell = player:GetAttribute("Crying")
		local own = mine
		local spot: Vector3? = nil
		if step and step.kind == "listen" and type(shell) == "number" then
			local at = WorldDef.Trail.shells[shell]
			spot = Vector3.new(at[1], WorldDef.heightAt(at[1], at[2]) + 4, at[2])
		elseif own and own:GetAttribute("State") == "sit" then
			spot = own.Position
		end
		if spot and os.clock() > nextSob then
			nextSob = os.clock() + 1.7 + math.random() * 1.6
			Sound.play("sniff", { at = spot, reach = 210, volume = 3, pitch = 1.35 })
			task.delay(0.5, Sound.play, "ping", { at = spot, reach = 210, volume = 2.2, pitch = 1.2 })
		end

		local warmth = own and own:GetAttribute("Warmth")
		TweenService:Create(card, EASE, { GroupTransparency = if warmth then 0 else 1 }):Play()
		if type(warmth) == "number" then
			local share = math.clamp(warmth / 100, 0, 1)
			label.Text = if share < 0.28 then "Nib is going soft" else "Nib"
			TweenService:Create(fill, EASE, {
				Size = UDim2.fromScale(share, 1),
				BackgroundColor3 = Color3.fromRGB(104, 142, 196):Lerp(Color3.fromRGB(255, 160, 74), share),
			}):Play()
		end
	end
end

return Company
