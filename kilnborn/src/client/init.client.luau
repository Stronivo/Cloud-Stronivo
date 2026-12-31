--!strict
-- The one LocalScript. Controllers draw state and ask the server for things.
local ORDER = {
	"Menu",
	"Yard",
	"Surfaces",
	"Detail",
	"Heavens",
	"Weather",
	"Volcano",
	"Sounds",
	"Toasts",
	"Vitals",
	"Creatures",
	"Falls",
	"Combat",
	"Mounts",
	"Drafts",
	"Races",
	"Satchel",
	"Talk",
	"Subtitles",
	"Company",
	"Watching",
	"Gather",
	"Chart",
	"Tracker",
}
local Net = require((script :: any).Net)
require((script :: any).Sound).start()
for _, name in ORDER do
	-- some controllers keep a loop running after they have set themselves up
	task.spawn(require((script :: any).Controllers[name]).start)
end
require((script :: any).Shake).start()
require((script :: any).Store).start()
Net.fire("Ready")
