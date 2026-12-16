--!strict
-- Server bootstrap: requires every ModuleScript in Systems, calls init() on all,
-- then start() on all. Systems may depend on each other only after init().

type System = {
	init: ((self: any) -> ())?,
	start: ((self: any) -> ())?,
}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes")).setup()

-- Systems whose init() others depend on run first, in this order.
local FIRST = { "MeshService", "MapBuilder", "DataService" }

local systemsFolder = script:FindFirstChild("Systems")
local systems: { [string]: System } = {}
local order: { string } = {}

if systemsFolder then
	for _, child in systemsFolder:GetChildren() do
		if child:IsA("ModuleScript") then
			systems[child.Name] = (require :: any)(child)
			table.insert(order, child.Name)
		end
	end
end

table.sort(order, function(a: string, b: string)
	local ia = table.find(FIRST, a) or math.huge
	local ib = table.find(FIRST, b) or math.huge
	if ia ~= ib then
		return ia < ib
	end
	return a < b
end)

for _, name in order do
	local system = systems[name]
	if system.init then
		local ok, err = pcall(system.init, system)
		if not ok then
			warn(`[Server] {name}.init failed: {err}`)
		end
	end
end

for _, name in order do
	local system = systems[name]
	if system.start then
		task.spawn(function()
			local ok, err = pcall(system.start, system)
			if not ok then
				warn(`[Server] {name}.start failed: {err}`)
			end
		end)
	end
end

print("[Server] Steal a Papa Frita ready")
