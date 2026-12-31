--!strict
-- How much this machine is asked to draw. "auto" starts light on touch screens
-- and full elsewhere, and steps down for good when the picture keeps stuttering.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Store = require(script.Parent.Store)

local Quality = {
	light = false,
	-- a touch device, or a very small screen: known before any setting arrives
	small = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		or (UserInputService.TouchEnabled and not UserInputService.MouseEnabled),
}
local SLOW, PATIENCE = 28, 20 -- frames a second, seconds of it in a row
local listeners: { (boolean) -> () } = {}
local struggling = false

local function decide()
	local wish = if Store.profile then Store.profile.settings.detail else "auto"
	local light = wish == "light" or (wish ~= "full" and (Quality.small or struggling))
	if light ~= Quality.light then
		Quality.light = light
		for _, listener in listeners do
			task.spawn(listener, light)
		end
	end
end

-- Calls back now and on every change.
function Quality.watch(listener: (boolean) -> ())
	table.insert(listeners, listener)
	task.spawn(listener, Quality.light)
end

-- For things that are built once: waits a moment for the saved choice.
function Quality.settled(): boolean
	local limit = os.clock() + 4
	while not Store.profile and os.clock() < limit do
		task.wait()
	end
	decide()
	return Quality.light
end

-- Tries a choice out before the server has answered.
function Quality.try(wish: string)
	if Store.profile then
		Store.profile.settings.detail = wish
	end
	struggling = false
	decide()
end

-- `playing` says whether the picture counts: not in menus, not while loading.
function Quality.start(playing: () -> boolean)
	Quality.light = Quality.small
	Store.watch(decide)
	local slow, frames, since = 0, 0, os.clock()
	RunService.PreRender:Connect(function()
		frames += 1
		local passed = os.clock() - since
		if passed < 1 then
			return
		end
		local rate = frames / passed
		frames, since = 0, os.clock()
		-- a second that took far longer than a second was a hidden window
		slow = if playing() and passed < 1.6 and rate < SLOW then slow + 1 else 0
		if slow >= PATIENCE and not struggling then
			struggling = true
			decide()
		end
	end)
end

return Quality
