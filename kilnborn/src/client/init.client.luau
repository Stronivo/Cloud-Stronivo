--!strict
-- The one LocalScript. Controllers draw state and ask the server for things.
local ORDER = { "Toasts", "Vitals", "Creatures", "Combat", "Mounts" }
local Net = require((script :: any).Net)
for _, name in ORDER do
	require((script :: any).Controllers[name]).start()
end
Net.fire("Ready")
