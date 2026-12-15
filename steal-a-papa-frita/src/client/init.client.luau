--!strict
-- Client bootstrap: requires every ModuleScript in Controllers, calls init() then start().

type Controller = {
	init: ((self: any) -> ())?,
	start: ((self: any) -> ())?,
}

local controllersFolder = script:FindFirstChild("Controllers")
local controllers: { [string]: Controller } = {}

if controllersFolder then
	for _, child in controllersFolder:GetChildren() do
		if child:IsA("ModuleScript") then
			controllers[child.Name] = (require :: any)(child)
		end
	end
end

for name, controller in controllers do
	if controller.init then
		local ok, err = pcall(controller.init, controller)
		if not ok then
			warn(`[Client] {name}.init failed: {err}`)
		end
	end
end

for name, controller in controllers do
	if controller.start then
		task.spawn(function()
			local ok, err = pcall(controller.start, controller)
			if not ok then
				warn(`[Client] {name}.start failed: {err}`)
			end
		end)
	end
end
