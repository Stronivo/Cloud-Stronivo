--!strict
-- World prompts on the client: kiosks with an OpenUI attribute open their window;
-- on Papas in bases, "Steal" is hidden on your own Papas and "Manage" is hidden on
-- everyone else's (the server rejects both anyway). "Manage" opens the Manage window.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Windows = require(script.Parent.Parent.UI.Windows)
local ManageController = require(script.Parent.ManageController)

local PromptController = {}

local player = Players.LocalPlayer

local function isMine(prompt: ProximityPrompt): boolean
	local model = prompt:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:GetAttribute("OwnerId") == player.UserId
end

-- Steal prompts on your own Papas, Manage prompts on other players' Papas.
local function shouldHide(prompt: ProximityPrompt): boolean
	if prompt.Name == "StealPrompt" then
		return isMine(prompt)
	elseif prompt.Name == "ManagePrompt" then
		return not isMine(prompt)
	end
	return false
end

local function watch(prompt: ProximityPrompt)
	if not shouldHide(prompt) then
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
		if prompt.Name == "ManagePrompt" and isMine(prompt) then
			local model = prompt:FindFirstAncestorOfClass("Model")
			if model then
				ManageController.open(model)
			end
			return
		end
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
