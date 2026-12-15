--!strict
-- World-space layout shared by the server (MapBuilder) and the client (zone lighting,
-- minimap arrows). All positions are in studs. Ground level of every island is y = 0.

local Layout = {}

Layout.HUB_RADIUS = 175
Layout.TRACK_INNER = 150
Layout.TRACK_OUTER = 168
Layout.TRACK_GATES = 8

Layout.PLOT_COUNT = 8
Layout.PLOT_RADIUS = 290
Layout.PLOT_SIZE = Vector3.new(96, 1, 72)
Layout.PLOT_LANDING = 9 -- depth of the stone landing in front of each base door

Layout.SPAWN = Vector3.new(0, 3, 95)
Layout.STATUE = Vector3.new(0, 0, 0)
Layout.CONVEYOR_RADIUS = 48

-- Islands for the non-hub worlds. City is the hub itself.
local WORLD_CENTERS: { [string]: Vector3 } = {
	City = Vector3.new(0, 0, 0),
	Desert = Vector3.new(1400, 0, 0),
	Frozen = Vector3.new(-1400, 0, 0),
	Volcano = Vector3.new(0, 0, 1400),
	Space = Vector3.new(0, 250, -1400),
}
Layout.WORLD_CENTERS = table.freeze(WORLD_CENTERS)
Layout.WORLD_RADIUS = 130

-- Treadmill row, inside the hub, west side.
Layout.TREADMILL_ORIGIN = Vector3.new(-110, 0, -30)
Layout.TREADMILL_SPACING = 14

-- Hub buildings
Layout.SHOP = Vector3.new(105, 0, -40)
Layout.INDEX = Vector3.new(105, 0, 40)
Layout.REBIRTH = Vector3.new(0, 0, -115)
Layout.BOARDS = Vector3.new(-60, 0, 110)
Layout.PORTALS_CENTER = Vector3.new(0, 0, 130)

-- Returns the CFrame of plot i (1..PLOT_COUNT), facing the hub centre.
function Layout.plotCFrame(i: number): CFrame
	local angle = (i - 0.5) / Layout.PLOT_COUNT * math.pi * 2
	local position = Vector3.new(math.cos(angle), 0, math.sin(angle)) * Layout.PLOT_RADIUS
	return CFrame.lookAt(position, Vector3.zero)
end

-- Which world island is a position on? (nil = in the air / between islands)
function Layout.worldAt(position: Vector3): string?
	for id, center in Layout.WORLD_CENTERS do
		local flat = Vector3.new(position.X - center.X, 0, position.Z - center.Z)
		local radius = if id == "City" then Layout.PLOT_RADIUS + 60 else Layout.WORLD_RADIUS + 20
		if flat.Magnitude <= radius and math.abs(position.Y - center.Y) < 200 then
			return id
		end
	end
	return nil
end

return table.freeze(Layout)
