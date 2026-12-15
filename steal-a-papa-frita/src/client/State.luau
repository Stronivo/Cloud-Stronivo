--!strict
-- Latest ClientState from the server plus a Changed signal. UI renders from this;
-- it never computes rewards or prices on its own authority.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Signal = require(Shared:WaitForChild("Signal"))
local Types = require(Shared:WaitForChild("Types"))

local State = {
	current = nil :: Types.ClientState?,
	Changed = Signal.new() :: Signal.Signal<Types.ClientState>,
}

Remotes.event("StateChanged").OnClientEvent:Connect(function(snapshot: Types.ClientState)
	State.current = snapshot
	State.Changed:Fire(snapshot)
end)

task.spawn(function()
	for _ = 1, 20 do
		local ok, snapshot = pcall(function()
			return Remotes.func("GetState"):InvokeServer()
		end)
		if ok and snapshot then
			if not State.current then
				State.current = snapshot
				State.Changed:Fire(snapshot)
			end
			return
		end
		task.wait(1)
	end
end)

-- Calls fn now (if state exists) and on every change.
function State.observe(fn: (Types.ClientState) -> ())
	if State.current then
		task.spawn(fn, State.current)
	end
	State.Changed:Connect(fn)
end

return State
