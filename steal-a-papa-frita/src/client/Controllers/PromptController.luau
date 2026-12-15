--!strict
-- World prompts on the client: kiosks with an OpenUI attribute open their window,
-- and "Robar" prompts on your own papas are hidden (the server rejects them anyway).

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Windows = require(script.Parent.Parent.UI.Windows)

local PromptController = {}

local player = Players.LocalPlayer

local function isOwnStealPrompt(prompt: ProximityPrompt): boolean
	if prompt.Name ~= "StealPrompt" then
		return false
	end
	local model = prompt:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:GetAttribute("OwnerId") == player.UserId
end

local function watch(prompt: ProximityPrompt)
	if not isOwnStealPrompt(prompt) then
		return
	end
	prompt.Enabled = false
	prompt:GetPropertyChangedSignal("Enabled"):Connect(function()
		if prompt.Enabled then
			prompt.Enabled = false
		end
	end)
end

function PromptController.start(_self: any)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local target = prompt.Parent
		local ui = target and target:GetAttribute("OpenUI")
		if type(ui) == "string" then
			Windows.open(ui)
		end
	end)

	local map = workspace:WaitForChild("PapaMap", 30)
	if not map then
		return
	end
	local papas = map:WaitForChild("Papas", 30)
	if not papas then
		return
	end
	for _, d in papas:GetDescendants() do
		if d:IsA("ProximityPrompt") then
			watch(d)
		end
	end
	papas.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") then
			task.defer(watch, d)
		end
	end)
end

return PromptController
