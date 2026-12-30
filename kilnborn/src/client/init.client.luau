--!strict
-- The one LocalScript. Controllers draw state and ask the server for things.
local ORDER = {
	"Menu",
	"Surfaces",
	"Toasts",
	"Vitals",
	"Creatures",
	"Tails",
	"Falls",
	"Combat",
	"Mounts",
	"Satchel",
	"Talk",
	"Gather",
	"Tracker",
}
local Net = require((script :: any).Net)
for _, name in ORDER do
	-- some controllers keep a loop running after they have set themselves up
	task.spawn(require((script :: any).Controllers[name]).start)
end
require((script :: any).Store).start()
Net.fire("Ready")
