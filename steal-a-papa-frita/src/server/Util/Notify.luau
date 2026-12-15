--!strict
-- Toast messages to clients. kind: "info" | "good" | "bad" | "money" | "rare"

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local remote = Remotes.event("Notify")

local Notify = {}

function Notify.send(player: Player, text: string, kind: string?)
	remote:FireClient(player, text, kind or "info")
end

function Notify.all(text: string, kind: string?)
	remote:FireAllClients(text, kind or "info")
end

return Notify
