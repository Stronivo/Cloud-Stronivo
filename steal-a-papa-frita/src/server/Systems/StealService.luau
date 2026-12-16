--!strict
-- Stealing, fully server-side. The owner's data only changes when the thief reaches
-- their own base, so a crash mid-steal can never duplicate or lose a papa.
--
-- Rules: hold E (StealPrompt) on a papa in someone else's base; base must not be
-- locked or protected; thief carries nothing and is off cooldown. The owner gets an
-- alert; touching the thief, the thief dying or leaving, or taking longer than
-- STOLEN_CARRY_TIMEOUT returns the papa.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Papas = require(Shared.Config.Papas)
local Growth = require(Shared.Config.Growth)
local PapaModels = require(Shared.PapaModels)
local Remotes = require(Shared.Remotes)

local CarryService = require(script.Parent.CarryService)
local DataService = require(script.Parent.DataService)
local MapBuilder = require(script.Parent.MapBuilder)
local PlotService = require(script.Parent.PlotService)
local StateService = require(script.Parent.StateService)
local Character = require(script.Parent.Parent.Util.Character)
local Notify = require(script.Parent.Parent.Util.Notify)

type Steal = {
	thief: Player,
	owner: Player,
	slot: number,
	papaId: string,
	golden: boolean,
	growth: number,
}

local TAG_DISTANCE = 6
local MAX_PROMPT_DISTANCE = 14

local StealService = {}

local active: { [Player]: Steal } = {} -- thief -> steal
local cooldownUntil: { [Player]: number } = {}

local function decorateThief(thief: Player)
	local character = thief.Character
	if not character then
		return
	end
	local highlight = Instance.new("Highlight")
	highlight.Name = "ThiefHighlight"
	highlight.FillColor = Color3.fromRGB(226, 50, 31)
	highlight.FillTransparency = 0.6
	highlight.OutlineColor = Color3.fromRGB(255, 80, 60)
	highlight.Parent = character
	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local gui = Instance.new("BillboardGui")
		gui.Name = "ThiefTag"
		gui.Size = UDim2.fromOffset(160, 40)
		gui.StudsOffset = Vector3.new(0, 9, 0)
		gui.AlwaysOnTop = true
		gui.Adornee = head
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.Font = Enum.Font.FredokaOne
		text.TextScaled = true
		text.TextColor3 = Color3.fromRGB(255, 60, 40)
		text.Text = "THIEF!"
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Color = Color3.new(1, 1, 1)
		stroke.Parent = text
		text.Parent = gui
		gui.Parent = character
	end
end

local function finishSteal(steal: Steal, reason: CarryService.EndReason)
	if active[steal.thief] ~= steal then
		return
	end
	active[steal.thief] = nil
	local thief, owner = steal.thief, steal.owner
	local def = Papas.get(steal.papaId)
	local name = if def then def.name else steal.papaId

	if
		reason == "delivered"
		and owner.Parent
		and DataService.get(owner)
		and DataService.get(thief)
	then
		local ownerData = DataService.get(owner) :: any
		local owned = PlotService.findOwned(ownerData, steal.slot)
		if owned and owned.id == steal.papaId and PlotService.freeSlot(thief) then
			PlotService.removePapa(owner, steal.slot)
			local added =
				PlotService.addPapa(thief, steal.papaId, steal.golden, false, steal.growth)
			if added then
				local thiefData = DataService.get(thief) :: any
				thiefData.totalStolen += 1
				StateService.markDirty(thief)
				Notify.send(thief, "You stole " .. name .. "!", "good")
				Notify.send(owner, thief.DisplayName .. " stole your " .. name .. ".", "bad")
				Remotes.event("StealAlert")
					:FireClient(owner, { state = "lost", thief = thief.UserId })
				return
			end
		end
	end

	-- Anything else: the papa goes back to the owner's slot.
	if owner.Parent then
		PlotService.setHidden(owner, steal.slot, false)
		Notify.send(owner, name .. " is back in your base!", "good")
		Remotes.event("StealAlert"):FireClient(owner, { state = "returned", thief = thief.UserId })
	end
	if thief.Parent then
		Notify.send(
			thief,
			if reason == "timeout"
				then "Too slow! The stolen Papa ran back to its owner."
				else "The Papa went back to its owner!",
			"bad"
		)
	end
end

local function tryStart(thief: Player, prompt: ProximityPrompt)
	local plotIndex = prompt:GetAttribute("PlotIndex")
	local slot = prompt:GetAttribute("Slot")
	if type(plotIndex) ~= "number" or type(slot) ~= "number" then
		return
	end
	local owner = PlotService.ownerOf(plotIndex)
	if not owner or owner == thief then
		return
	end
	local thiefData = DataService.get(thief)
	local ownerData = DataService.get(owner)
	if not thiefData or not ownerData then
		return
	end
	local now = os.clock()
	if now < (cooldownUntil[thief] or 0) then
		Notify.send(
			thief,
			string.format("Wait %ds before stealing again.", math.ceil(cooldownUntil[thief] - now)),
			"bad"
		)
		return
	end
	if CarryService.isCarrying(thief) then
		return
	end
	if PlotService.isLocked(plotIndex) then
		Notify.send(thief, "This base is locked!", "bad")
		return
	end
	if PlotService.isProtected(plotIndex) then
		Notify.send(thief, "This base is protected (new player).", "bad")
		return
	end
	if not PlotService.freeSlot(thief) then
		Notify.send(thief, "Your base is full.", "bad")
		return
	end
	local owned = PlotService.findOwned(ownerData, slot)
	if not owned or PlotService.isHidden(owner, slot) or PlotService.isPending(owner, slot) then
		return
	end
	if not Growth.stealable(owned.growth) then
		Notify.send(thief, "Only baby Papas can be stolen!", "bad")
		return
	end
	local model = PlotService.slotModel(owner, slot)
	local thiefPosition = Character.position(thief)
	if not model or not thiefPosition then
		return
	end
	if (thiefPosition - model:GetPivot().Position).Magnitude > MAX_PROMPT_DISTANCE then
		return
	end
	if not MapBuilder.isInsidePlot(plotIndex, thiefPosition) then
		return
	end
	local def = Papas.get(owned.id)
	if not def then
		return
	end

	local steal: Steal = {
		thief = thief,
		owner = owner,
		slot = slot,
		papaId = owned.id,
		golden = owned.golden,
		growth = owned.growth,
	}
	local carried =
		PapaModels.build(def, { golden = owned.golden, scale = Growth.stage(owned.growth).scale })
	local started = CarryService.begin(thief, carried, {
		kind = "stolen",
		timeout = Economy.STOLEN_CARRY_TIMEOUT,
		onEnd = function(reason)
			finishSteal(steal, reason)
		end,
	})
	if not started then
		carried:Destroy()
		return
	end
	active[thief] = steal
	cooldownUntil[thief] = now + Economy.STEAL_COOLDOWN
	PlotService.setHidden(owner, slot, true)
	decorateThief(thief)
	Notify.send(thief, "Run to your base!", "good")
	Remotes.event("StealAlert"):FireClient(owner, {
		state = "stealing",
		thief = thief.UserId,
		thiefName = thief.DisplayName,
		papa = def.name,
	})
end

function StealService.isStealing(player: Player): boolean
	return active[player] ~= nil
end

function StealService.init(_self: any)
	DataService.ProfileReleasing:Connect(function(owner)
		for thief, steal in active do
			if steal.owner == owner then
				CarryService.cancel(thief, "cancelled")
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		cooldownUntil[player] = nil
	end)
end

function StealService.start(_self: any)
	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		if prompt.Name == "StealPrompt" then
			tryStart(player, prompt)
		end
	end)
	-- Owner tags the thief to get the papa back.
	task.spawn(function()
		while true do
			task.wait(0.2)
			for thief, steal in active do
				local a = Character.position(thief)
				local b = Character.position(steal.owner)
				if a and b and (a - b).Magnitude <= TAG_DISTANCE then
					CarryService.cancel(thief, "cancelled")
					Notify.send(steal.owner, "You caught the thief!", "good")
				end
			end
		end
	end)
end

return StealService
