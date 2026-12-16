--!strict
-- Single registry of remotes. The server creates them (Remotes.setup()), clients wait
-- for them. Every client->server remote MUST be validated + rate limited on the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "Remotes"

-- RemoteEvents (both directions unless noted)
local EVENTS = {
	"StateChanged", -- s->c: ClientState snapshot
	"Notify", -- s->c: toast { text, kind }
	"EventAnnounce", -- s->c: upcoming / started / ended server event
	"StealAlert", -- s->c: your papa is being stolen
	"PapaGrew", -- s->c: { slot, stage, name } one of your papas grew up
	"Effect", -- s->c: { kind, position, text } one-shot visual effect
	"BuyTreadmill", -- c->s: tier
	"BuyUpgrade", -- c->s: upgrade id
	"ToggleLock", -- c->s
	"Rebirth", -- c->s
	"ClaimDaily", -- c->s
	"ClaimIndexReward", -- c->s: rarity id
	"TeleportWorld", -- c->s: world id
	"SetBaseColor", -- c->s: palette index
	"ManagePapa", -- c->s: action ("sell" | "release" | "move"), slot, target slot (move)
}

-- RemoteFunctions (c->s request/response)
local FUNCTIONS = {
	"GetState", -- returns ClientState
	"GetLeaderboards", -- returns cached leaderboard tables
}

local Remotes = {}

local function folder(): Folder
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if existing then
			return existing :: Folder
		end
		local created = Instance.new("Folder")
		created.Name = FOLDER_NAME
		created.Parent = ReplicatedStorage
		return created
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

-- Server only: create every remote. Safe to call more than once.
function Remotes.setup()
	assert(RunService:IsServer(), "Remotes.setup is server-only")
	local root = folder()
	for _, name in EVENTS do
		if not root:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = root
		end
	end
	for _, name in FUNCTIONS do
		if not root:FindFirstChild(name) then
			local remote = Instance.new("RemoteFunction")
			remote.Name = name
			remote.Parent = root
		end
	end
end

function Remotes.event(name: string): RemoteEvent
	assert(table.find(EVENTS, name), `unknown RemoteEvent {name}`)
	local root = folder()
	if RunService:IsServer() then
		Remotes.setup()
		return root:FindFirstChild(name) :: RemoteEvent
	end
	return root:WaitForChild(name) :: RemoteEvent
end

function Remotes.func(name: string): RemoteFunction
	assert(table.find(FUNCTIONS, name), `unknown RemoteFunction {name}`)
	local root = folder()
	if RunService:IsServer() then
		Remotes.setup()
		return root:FindFirstChild(name) :: RemoteFunction
	end
	return root:WaitForChild(name) :: RemoteFunction
end

return Remotes
