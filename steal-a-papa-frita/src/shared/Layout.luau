--!strict
-- World-space layout shared by the server (MapBuilder) and the client (zone lighting).
-- The map is one long straight road. "s" is the distance along the road: the
-- entrance is at s = 0 and the road runs towards -Z, so world Z = -s. X is across
-- the road (0 = road centre). Ground level is y = 0 everywhere.
--
--   s < HOME_END        Home: entrance signs, 8 player bases (4 per side), the shop
--                       belt down the middle, the plaza with Shop and Rebirth
--   HOME_END            the big PAPA FRITA gate
--   zones               Farm, City, Desert, Candy, Frozen, Mushroom, Jungle, Volcano, one
--                       after another, ZONE_LENGTH each, an arch at every start

local Layout = {}

Layout.ROAD_WIDTH = 44
Layout.HALF_WIDTH = 190 -- walkable ground reaches x = ±HALF_WIDTH, cliffs beyond
Layout.FRONT = -70 -- s of the front edge of the map
Layout.HOME_END = 560
Layout.ZONE_LENGTH = 300
Layout.ZONE_ORDER =
	table.freeze({ "Farm", "City", "Desert", "Candy", "Frozen", "Mushroom", "Jungle", "Volcano" })
Layout.ROAD_END = Layout.HOME_END + Layout.ZONE_LENGTH * #Layout.ZONE_ORDER
Layout.BACK = Layout.ROAD_END + 160 -- s of the back edge (behind the volcano)

Layout.PLOT_COUNT = 8
Layout.PLOT_SIZE = Vector3.new(96, 1, 72)
Layout.PLOT_LANDING = 9 -- depth of the stone landing in front of each base door
Layout.PLOT_SPACING = 108
Layout.PLOT_FIRST_S = 78

Layout.SPAWN = Vector3.new(0, 3, 30)

function Layout.point(s: number, x: number?, y: number?): Vector3
	return Vector3.new(x or 0, y or 0, -s)
end

function Layout.sOf(position: Vector3): number
	return -position.Z
end

-- Start and end s of a zone (nil for an unknown id).
function Layout.zoneRange(id: string): (number, number)
	local index = table.find(Layout.ZONE_ORDER, id)
	if not index then
		return 0, Layout.HOME_END
	end
	local start = Layout.HOME_END + (index - 1) * Layout.ZONE_LENGTH
	return start, start + Layout.ZONE_LENGTH
end

-- Plot i (1..PLOT_COUNT): odd on the left (x < 0), even on the right; the
-- entrance (-Z of the plot frame) faces the road.
function Layout.plotCFrame(i: number): CFrame
	local row = math.floor((i - 1) / 2)
	local side = if i % 2 == 1 then -1 else 1
	local s = Layout.PLOT_FIRST_S + row * Layout.PLOT_SPACING
	local x = side * (Layout.ROAD_WIDTH / 2 + Layout.PLOT_LANDING + Layout.PLOT_SIZE.Z / 2)
	local position = Layout.point(s, x)
	return CFrame.lookAt(position, Vector3.new(0, 0, position.Z))
end

-- Which zone is a position in? "Home" for the base area, nil off the map.
function Layout.worldAt(position: Vector3): string?
	local s = Layout.sOf(position)
	if s < Layout.FRONT - 20 or s > Layout.BACK + 20 or math.abs(position.X) > 400 then
		return nil
	end
	if s < Layout.HOME_END then
		return "Home"
	end
	local index = math.clamp(
		math.floor((s - Layout.HOME_END) / Layout.ZONE_LENGTH) + 1,
		1,
		#Layout.ZONE_ORDER
	)
	return Layout.ZONE_ORDER[index]
end

return table.freeze(Layout)
