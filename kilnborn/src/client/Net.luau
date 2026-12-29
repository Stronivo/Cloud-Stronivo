--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = ReplicatedStorage:WaitForChild("Remotes")

local Net = {}
function Net.on(name: string, handler: (...any) -> ())
	return (folder:WaitForChild(name) :: RemoteEvent).OnClientEvent:Connect(handler)
end
function Net.fire(name: string, ...: any)
	(folder:WaitForChild(name) :: RemoteEvent):FireServer(...)
end
return Net
