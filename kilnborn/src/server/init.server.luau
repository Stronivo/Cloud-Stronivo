--!strict
-- The one server Script. Systems are wired in this order (init), then started.
local Players = game:GetService("Players")
Players.CharacterAutoLoads = false

local ORDER = {
	"Net",
	"Place",
	"Profiles",
	"Meshes",
	"World",
	"Avatar",
	"Lobby",
	"Vitals",
	"Skies",
	"Journey",
	"Creatures",
	"Combat",
	"Mounts",
	"Learning",
	"Races",
	"Talk",
	"Satchel",
	"Company",
	"Hearth",
}
local systems = {}
for _, name in ORDER do
	table.insert(systems, { name = name, module = require((script :: any).Systems[name]) :: any })
end
for _, system in systems do
	if system.module.init then
		system.module.init()
	end
end
for _, system in systems do
	if system.module.start then
		task.spawn(system.module.start)
	end
end
print("[KILNBORN] server started: " .. table.concat(ORDER, ", "))
