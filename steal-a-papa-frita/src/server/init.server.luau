--!strict
-- Server bootstrap: requires every ModuleScript in Systems, calls init() on all,
-- then start() on all. Systems may depend on each other only after init().

type System = {
	init: ((self: any) -> ())?,
	start: ((self: any) -> ())?,
}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes")).setup()

local systemsFolder = script:FindFirstChild("Systems")
local systems: { [string]: System } = {}

if systemsFolder then
	for _, child in systemsFolder:GetChildren() do
		if child:IsA("ModuleScript") then
			systems[child.Name] = (require :: any)(child)
		end
	end
end

for name, system in systems do
	if system.init then
		local ok, err = pcall(system.init, system)
		if not ok then
			warn(`[Server] {name}.init falló: {err}`)
		end
	end
end

for name, system in systems do
	if system.start then
		task.spawn(function()
			local ok, err = pcall(system.start, system)
			if not ok then
				warn(`[Server] {name}.start falló: {err}`)
			end
		end)
	end
end

print("[Server] Steal a Papa Frita listo")
