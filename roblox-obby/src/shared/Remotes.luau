--!strict
-- Single place that owns every remote. The server creates them, the client waits for them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "Remotes"

local folder: Folder
if RunService:IsServer() then
	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
else
	folder = ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

local function event(name: string): RemoteEvent
	if RunService:IsServer() then
		local remote = folder:FindFirstChild(name)
		if remote and remote:IsA("RemoteEvent") then
			return remote
		end
		local created = Instance.new("RemoteEvent")
		created.Name = name
		created.Parent = folder
		return created
	end
	return folder:WaitForChild(name) :: RemoteEvent
end

local function func(name: string): RemoteFunction
	if RunService:IsServer() then
		local remote = folder:FindFirstChild(name)
		if remote and remote:IsA("RemoteFunction") then
			return remote
		end
		local created = Instance.new("RemoteFunction")
		created.Name = name
		created.Parent = folder
		return created
	end
	return folder:WaitForChild(name) :: RemoteFunction
end

return {
	-- server -> client: (state: ClientState)
	StateChanged = event("StateChanged"),
	-- server -> client: (text: string, kind: "info" | "good" | "bad")
	Notify = event("Notify"),
	-- server -> client: (coinId: string, respawnSeconds: number)
	CoinCollected = event("CoinCollected"),
	-- client -> server: (action: ShopAction, itemId: string?) -> ShopResult
	ShopRequest = func("ShopRequest"),
	-- client -> server: () -> ClientState? (initial pull, in case the push was missed)
	GetState = func("GetState"),
}
