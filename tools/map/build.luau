--[[
	Builds the JUNKSHOT Stage 1 map into src/map/Map.rbxm (Rojo syncs it to Workspace.Map).

	Run from the project root:   lune run tools/map/build
	WARNING: src/map/Map.rbxm now contains edits made by hand in Studio (2026-11-27). Building
	again would throw them away, so it only runs with:  lune run tools/map/build --overwrite

	Layout (top view, origin = center, ground top at y = 0 = the Baseplate's top)

	        corner landmark          BASE              corner landmark
	                   BASE    +-- ring road --+    BASE
	                     zone  |   spoke       |  zone
	            BASE ----spoke-- PLAZA (spawns, --spoke---- BASE
	                     zone  |  recycler site)  zone
	                   BASE    +---------------+    BASE
	        corner landmark          BASE              corner landmark

	  - PLAZA: r = 40 around the origin. 4 spawns and the reserved Recycling Machine site.
	  - 4 SPOKES (0/90/180/270 deg) connect the plaza with the RING ROAD (r = 150).
	  - 4 COLLECTION ZONES in the diagonals (45/135/225/315 deg), each with its own look and
	    a tagged JunkSpawn area. Props sit only on their outer edges, so the inner side
	    (towards the plaza) is always open.
	  - 8 BASE PLOTS outside the ring road (r = 180), reserved for a later stage.
	  - Container wall + invisible collision wall at |x|, |z| = 223; pines behind it.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Prefabs = require("./Prefabs")
local Plaza = require("./Plaza")
local Locations = require("./Locations")
local RaceZone = require("./RaceZone")

local Instance = roblox.Instance
local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame
local Color3 = roblox.Color3
local Enum = roblox.Enum
local C = Prefabs.Colors
local Part = Prefabs.Part

local OUTPUT = "src/map/Map.rbxm"

if not table.find(process.args, "--overwrite") then
	error("Map.rbxm has hand-made edits from Studio; add --overwrite to replace them", 0)
end

local PLAZA_RADIUS = 40
local SPOKE_WIDTH = 12
local RING_RADIUS = 150
local RING_WIDTH = 14
local PLOT_RADIUS = 180
local PLOT_SIZE = 44
local ZONE_RADIUS = 92
local ZONE_SIZE = 66
local YARD_HALF = 223 -- inner face of the boundary
local RECYCLER_SITE_SIZE = 28

---------------------------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------------------------

local function polar(radius, degrees)
	local angle = math.rad(degrees)
	return Vector3.new(radius * math.cos(angle), 0, radius * math.sin(angle))
end

-- CFrame at `position` whose -Z (front) looks towards `target` on the horizontal plane.
local function facing(position, target)
	return CFrame.lookAt(position, Vector3.new(target.X, position.Y, target.Z))
end

local function folder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function yaw(degrees)
	return CFrame.Angles(0, math.rad(degrees), 0)
end

local map = Instance.new("Folder")
map.Name = "Map"

local ORIGIN = Vector3.new(0, 0, 0)

---------------------------------------------------------------------------------------------
-- Ground: spokes and ring road (thin, slightly darker "plowed" paths)
---------------------------------------------------------------------------------------------

local ground = folder(map, "Paths")

for index, degrees in { 0, 90, 180, 270 } do
	local length = RING_RADIUS - PLAZA_RADIUS + 4
	local center = polar(PLAZA_RADIUS + length / 2 - 2, degrees)
	Part(ground, {
		Name = `Spoke{index}`,
		Size = Vector3.new(SPOKE_WIDTH, 0.2, length),
		CFrame = facing(center, ORIGIN) * CFrame.new(0, 0.1, 0),
		Color = C.Path,
		CastShadow = false,
	})
end

for index = 0, 7 do
	local a = index * 45
	local fromPoint = polar(RING_RADIUS, a)
	local toPoint = polar(RING_RADIUS, a + 45)
	local center = (fromPoint + toPoint) / 2
	local length = (toPoint - fromPoint).Magnitude + RING_WIDTH * 0.42 -- overlap the joints
	-- Alternate heights by 0.01 so overlapping joints never z-fight.
	local height = if index % 2 == 0 then 0.1 else 0.11
	Part(ground, {
		Name = `Ring{index + 1}`,
		Size = Vector3.new(RING_WIDTH, 0.2, length),
		CFrame = facing(center, toPoint) * CFrame.new(0, height, 0),
		Color = C.Path,
		CastShadow = false,
	})
end

---------------------------------------------------------------------------------------------
-- Plaza: spawns, bollards, lamps and the reserved Recycling Machine site
---------------------------------------------------------------------------------------------

local plaza = folder(map, "Plaza")

Part(plaza, {
	Name = "Rim",
	Shape = Enum.PartType.Cylinder,
	Size = Vector3.new(0.3, PLAZA_RADIUS * 2 + 4, PLAZA_RADIUS * 2 + 4),
	CFrame = CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)),
	Color = C.Ice,
	CastShadow = false,
})
Part(plaza, {
	Name = "Floor",
	Shape = Enum.PartType.Cylinder,
	Size = Vector3.new(0.4, PLAZA_RADIUS * 2, PLAZA_RADIUS * 2),
	CFrame = CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
	Color = C.PlazaTop,
	CastShadow = false,
})

-- Reserved site: invisible marker for the future machine + yellow hazard frame on the floor.
local site = Part(plaza, {
	Name = "RecyclerSite",
	Size = Vector3.new(RECYCLER_SITE_SIZE, 1, RECYCLER_SITE_SIZE),
	CFrame = CFrame.new(0, 0.9, 0),
	Transparency = 1,
	CanCollide = false,
	CanQuery = false,
	CastShadow = false,
})
site:AddTag("RecyclerSite")
-- Machines are personal now (one per player, on their base plot); the plaza site stays
-- reserved for a future shared attraction.
site:SetAttribute("Reserved", "SharedAttraction")

local half = RECYCLER_SITE_SIZE / 2
for index, edge in {
	{ Vector3.new(RECYCLER_SITE_SIZE, 0.1, 1.4), Vector3.new(0, 0, -half) },
	{ Vector3.new(RECYCLER_SITE_SIZE, 0.1, 1.4), Vector3.new(0, 0, half) },
	{ Vector3.new(1.4, 0.1, RECYCLER_SITE_SIZE), Vector3.new(-half, 0, 0) },
	{ Vector3.new(1.4, 0.1, RECYCLER_SITE_SIZE), Vector3.new(half, 0, 0) },
} do
	Part(plaza, {
		Name = `SiteFrame{index}`,
		Size = edge[1],
		CFrame = CFrame.new(edge[2] + Vector3.new(0, 0.67, 0)), -- top 0.08 above the plaza's Ring4
		Color = C.Yellow,
		CastShadow = false,
	})
end
for _, corner in { Vector3.new(-1, 0, -1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, 1) } do
	Prefabs.Bollard(plaza, CFrame.new(corner * half + Vector3.new(0, 0.4, 0)), C.Orange)
end

local spawns = folder(map, "Spawns")
-- In front of the Scrap Dealer's counter (-Z side of the plaza), looking at it (+Z).
for index, x in { -18, -6, 6, 18 } do
	Prefabs.Spawn(spawns, CFrame.new(x, 0.4, -27) * yaw(180), index)
end

for index = 0, 7 do
	local degrees = 22.5 + index * 45
	Prefabs.Bollard(plaza, CFrame.new(polar(PLAZA_RADIUS - 3, degrees) + Vector3.new(0, 0.4, 0)), if index % 2 == 0
		then C.Orange
		else C.Teal)
end

local lights = folder(map, "Lamps")
for _, degrees in { 0, 90, 180, 270 } do
	-- Plaza lamps stand beside each spoke mouth.
	local position = polar(PLAZA_RADIUS - 4, degrees + 12) + Vector3.new(0, 0.4, 0)
	Prefabs.Lamp(lights, CFrame.new(position), true)
end

---------------------------------------------------------------------------------------------
-- Collection zones
---------------------------------------------------------------------------------------------

local zonesFolder = folder(map, "Zones")

-- Zone-local coordinates: x across, z along the radius; NEGATIVE z points OUTWARDS (back edge
-- at z = -33). The JunkSpawn area covers x in [-28, 28], z in [-21, 31]; props stay outside it.
local SPAWN_AREA = { X = 56, Z = 52, CenterZ = 5 }

local zones = {
	{
		Name = "Container Stacks",
		Degrees = 45,
		Accent = C.Orange,
		Build = function(parent, at)
			Prefabs.Container(parent, at(-16, 0, -28.5), C.Red)
			Prefabs.Container(parent, at(-16, 9, -28.5), C.Yellow)
			Prefabs.OpenContainer(parent, at(9, 0, -29, -62), C.Blue)
			Prefabs.Container(parent, at(33.5, 0, -12, 90), C.Teal)
			Prefabs.Barrel(parent, at(26, 0, -29), C.Orange)
			Prefabs.Barrel(parent, at(30, 0, -30.5), C.Red)
			Prefabs.Lamp(parent, at(-31, 0, -31), true)
		end,
	},
	{
		Name = "Tire Mountain",
		Degrees = 135,
		Accent = C.Purple,
		SpawnArea = { X = 42, Z = 52, CenterZ = 5 }, -- narrower: the mountain stands behind it
		Sign = { -5, 41 }, -- left of the field, clear of the small tire heap
		Build = function(parent, at)
			Locations.TireMountain(parent, at)
		end,
	},
	{
		Name = "Pine Hollow",
		SpawnArea = { X = 30, Z = 30, CenterZ = 0 }, -- the clearing
		Degrees = 225,
		Accent = C.Green,
		Build = function(parent, at)
			-- A small forest: trees in rows all around a clearing (the JunkSpawn area, SpawnArea
			-- below), open towards the plaza. `toPlaza` = local direction of the way in.
			local toPlaza = at(0, 0, 0):VectorToObjectSpace(ORIGIN - at(0, 0, 0).Position).Unit
			local side = Vector3.new(-toPlaza.Z, 0, toPlaza.X)
			local seed = 7
			local function random(min, max)
				seed = (seed * 1103515245 + 12345) % 2147483648
				return min + (max - min) * (seed / 2147483648)
			end
			for ring, radius in { 24.5, 31, 37 } do
				local count = ({ 15, 20, 22 })[ring]
				for index = 0, count - 1 do
					local angle = (index + (ring % 2) * 0.5) / count * math.pi * 2
					local x, z = math.cos(angle) * radius + random(-1.6, 1.6), math.sin(angle) * radius + random(-1.6, 1.6)
					local here = Vector3.new(x, 0, z)
					local ahead, across = here:Dot(toPlaza), math.abs(here:Dot(side))
					local inWay = ahead > 0 and across < 8
					local camp = (here - side * 27):Dot(here - side * 27) < 90 -- the tent's corner
					if not inWay and not camp and math.abs(x) < 39 and math.abs(z) < 39 then
						if ring == 1 then
							Prefabs.ForestPine(parent, at(x, 0, z, random(0, 90)), random(0.62, 0.95), true)
						else
							Prefabs.Pine(parent, at(x, 0, z, random(0, 90)), random(0.75, 1.2))
						end
					end
				end
			end
			local function spot(forward, across, turn)
				local p = toPlaza * forward + side * across
				return at(p.X, 0, p.Z, turn)
			end
			-- Camp: tent, fire, log seats
			Prefabs.Tent(parent, spot(-3, 27, 20), C.Red)
			Prefabs.Campfire(parent, spot(4, 23.5))
			Prefabs.FallenTrunk(parent, spot(9, 23, 70), 6)
			Prefabs.Stump(parent, spot(5, 19.8), 0.8)
			-- Undergrowth between the trees
			Prefabs.FallenTrunk(parent, spot(-18, -15, 35), 10)
			Prefabs.FallenTrunk(parent, spot(6, -24, 100), 8)
			Prefabs.LogPile(parent, spot(-22, 4, 60))
			for index, p in { { -21, -6 }, { -14, 18 }, { 14, -20 }, { -6, -21.5 }, { 18, 18 } } do
				Prefabs.Stump(parent, spot(p[1], p[2], index * 40), 0.8 + index % 3 * 0.15)
			end
			for index, p in { { 24, -11 }, { 24, 11 }, { 33, -11 }, { 33, 11 }, { -20, 12 }, { -20, -14 }, { 10, 21 }, { 0, -22 }, { -27, 0 } } do
				Prefabs.Bush(parent, spot(p[1], p[2], index * 50), 0.8 + index % 3 * 0.25)
			end
			for index, p in { { 19, -13 }, { -21, 17 }, { -10, -20 }, { 28, 13 } } do
				Prefabs.Rock(parent, spot(p[1], p[2], index * 70), 0.8 + index % 2 * 0.5)
			end
			for index, p in { { 16, 16 }, { -18, -10 }, { -16, 15.5 }, { 8, -20 }, { 20, -16 }, { -4, 21 } } do
				Prefabs.Mushrooms(parent, spot(p[1], p[2], index * 60))
			end
			Prefabs.SnowPile(parent, spot(-24, -20), 0.4)
			Prefabs.SnowPile(parent, spot(13, -27), 0.35)
			-- Way in: lamps on both sides
			Prefabs.Lamp(parent, spot(36, -9.5), true)
			Prefabs.Lamp(parent, spot(36, 9.5), false)
		end,
	},
	{
		Name = "Scrap Village",
		Degrees = 315,
		Accent = C.Blue,
		Build = function(parent, at)
			Prefabs.Cottage(parent, at(-19, 0, -28, 180), Color3.fromRGB(150, 190, 235), C.Red)
			Prefabs.Cottage(parent, at(14, 0, -28, 180), Color3.fromRGB(246, 214, 150), C.Teal)
			Prefabs.Barrel(parent, at(33, 0, -14), C.Green)
			Prefabs.Barrel(parent, at(33, 0, -18.5), C.Orange)
			Prefabs.Barrel(parent, at(30.5, 0, -30), C.Red)
			Prefabs.Lamp(parent, at(-1.5, 0, -30), true)
		end,
	},
}

for index, zone in zones do
	local center = polar(ZONE_RADIUS, zone.Degrees)
	local outward = polar(1, zone.Degrees)
	local zoneCFrame = CFrame.lookAt(center, center + outward) -- -Z points outwards

	local zoneFolder = folder(zonesFolder, `Zone{index}`)
	zoneFolder:SetAttribute("DisplayName", zone.Name)

	local function at(x, y, z, yawDegrees)
		return zoneCFrame * CFrame.new(x, y, z) * yaw(yawDegrees or 0)
	end

	Part(zoneFolder, {
		Name = "Ground",
		-- Top 0.3 above the yard's ground: 0.1 flickered (z-fighting) when seen from afar.
		Size = Vector3.new(ZONE_SIZE + 2, 0.3, ZONE_SIZE + 2),
		CFrame = zoneCFrame * CFrame.new(0, 0.15, 0),
		Color = C.Snow:Lerp(zone.Accent, 0.1),
		CastShadow = false,
	})
	local area = zone.SpawnArea or SPAWN_AREA
	Prefabs.JunkSpawnArea(zoneFolder, at(0, 0.1, area.CenterZ), area.X, area.Z, "JunkSpawnArea")
	-- Sign at the inner corner, readable from the plaza.
	local signAt = zone.Sign or { -22, 35 }
	Prefabs.Sign(zoneFolder, at(signAt[1], 0, signAt[2], 180), string.upper(zone.Name), zone.Accent)

	local props = folder(zoneFolder, "Props")
	zone.Build(props, at)
end

---------------------------------------------------------------------------------------------
-- Base plots (reserved, empty)
---------------------------------------------------------------------------------------------

local plots = folder(map, "BasePlots")
local plotColors = { C.Red, C.Orange, C.Yellow, C.Green, C.Teal, C.Blue, C.Purple, C.Ice }
for index = 1, 8 do
	local degrees = (index - 1) * 45
	local position = polar(PLOT_RADIUS, degrees)
	-- -Z faces the center, so the plot's sign stands at the ring road.
	Prefabs.BasePlot(plots, facing(position, ORIGIN), index, plotColors[index], PLOT_SIZE)
end

---------------------------------------------------------------------------------------------
-- Lamps along the spokes, decorations between areas, corner landmarks
---------------------------------------------------------------------------------------------

for index, degrees in { 0, 90, 180, 270 } do
	for step, radius in { 72, 122 } do
		local side = if (index + step) % 2 == 0 then 1 else -1
		local spokeCFrame = facing(polar(radius, degrees), ORIGIN)
		Prefabs.Lamp(lights, spokeCFrame * CFrame.new(side * (SPOKE_WIDTH / 2 + 3), 0, 0), step == 1)
	end
end

local decor = folder(map, "Decor")

-- Snow piles flanking the spokes near the ring road (outside zones and paths).
for _, degrees in { 0, 90, 180, 270 } do
	local spokeCFrame = facing(polar(132, degrees), ORIGIN)
	Prefabs.SnowPile(decor, spokeCFrame * CFrame.new(-17, 0, 0) * yaw(90), 0.55)
	Prefabs.SnowPile(decor, spokeCFrame * CFrame.new(17, 0, 0) * yaw(-90), 0.5)
end

-- Pines and snow in the strips between the plots and the boundary.
for index = 0, 7 do
	local degrees = index * 45 + 22.5
	local base = polar(196, degrees)
	if index == 6 then
		continue -- the path to the race gate runs here
	end
	Prefabs.Pine(decor, CFrame.new(base) * yaw(index * 17), 0.95 + (index % 3) * 0.1)
	Prefabs.SnowPile(decor, facing(polar(176, degrees), ORIGIN), 0.5)
end

-- Corner landmarks (outside the plots, inside the boundary).
local landmarks = folder(map, "Landmarks")
local function cornerCFrame(degrees, radius)
	local position = polar(radius, degrees)
	return facing(position, ORIGIN)
end

do -- North-east: the Crane Yard (junk falls here too)
	local position = polar(262, 45)
	-- Built by hand (not lookAt): -Z really points at the yard's center here.
	local cf = CFrame.new(position) * CFrame.Angles(0, math.atan2(position.X, position.Z), 0)
	Locations.CraneYard(landmarks, cf)
end
-- The other three corners: a small JunkSpawn area each, between the base plot and the corner's
-- landmark: at least 3 items lie in each (MinItems, JunkService), rarely more (SpawnWeight 0.3).
for _, degrees in { 135, 225, 315 } do
	local position = polar(if degrees == 135 then 218 else 226, degrees) -- 135: clear of Junk Mountain
	local cf = CFrame.new(position) * CFrame.Angles(0, math.atan2(position.X, position.Z), 0)
	local area = Prefabs.JunkSpawnArea(landmarks, cf, 24, 20, "CornerSpawnArea")
	area:SetAttribute("SpawnWeight", 0.3) -- MinItems keeps 3 here; few more on top
	area:SetAttribute("MinItems", 3)
end
do -- North-west: Junk Mountain
	local cf = cornerCFrame(135, 262)
	Prefabs.JunkHeap(landmarks, cf, 1.9, 7)
	Prefabs.JunkHeap(landmarks, cf * CFrame.new(-22, 0, -4), 0.9, 3)
	Prefabs.JunkHeap(landmarks, cf * CFrame.new(22, 0, -2), 0.8, 5)
end
do -- South-west: pine grove
	local cf = cornerCFrame(225, 262)
	for index, offset in { { 0, 0, 1.3 }, { -14, 6, 1 }, { 14, 4, 1.1 }, { -6, -12, 0.9 }, { 9, -11, 0.85 }, { -22, -6, 0.8 } } do
		Prefabs.Pine(landmarks, cf * CFrame.new(offset[1], 0, offset[2]) * yaw(index * 31), offset[3])
	end
	Prefabs.SnowPile(landmarks, cf * CFrame.new(0, 0, -20), 0.7)
end
do -- South-east: workshop corner
	local cf = cornerCFrame(315, 262)
	Prefabs.Cottage(landmarks, cf * CFrame.new(-8, 0, 2), Color3.fromRGB(236, 160, 140), C.Blue)
	Prefabs.TireStack(landmarks, cf * CFrame.new(12, 0, -6), 5)
	Prefabs.TireStack(landmarks, cf * CFrame.new(17, 0, 1), 3)
	Prefabs.JunkHeap(landmarks, cf * CFrame.new(10, 0, 14), 0.9, 13)
	Prefabs.Lamp(landmarks, cf * CFrame.new(-1, 0, -9), true)
end

---------------------------------------------------------------------------------------------
-- Boundary: container wall, invisible collision wall, backdrop pines
---------------------------------------------------------------------------------------------

local boundary = folder(map, "Boundary")
local wallColors = { C.Red, C.Blue, C.Yellow, C.Teal, C.Orange, C.Green, C.Purple }

local CONTAINER_STEP = 24.4
local sides = {
	{ Axis = "X", Sign = 1 },
	{ Axis = "X", Sign = -1 },
	{ Axis = "Z", Sign = 1 },
	{ Axis = "Z", Sign = -1 },
}
local wallIndex = 0
for _, side in sides do
	-- X sides run the full length (covering the corners); Z sides fit between them.
	local runHalf = if side.Axis == "X" then YARD_HALF + 9 else YARD_HALF
	local count = math.floor(runHalf * 2 / CONTAINER_STEP)
	local start = -((count - 1) * CONTAINER_STEP) / 2
	for index = 0, count - 1 do
		wallIndex += 1
		local along = start + index * CONTAINER_STEP
		if side.Axis == "X" and side.Sign == -1 and math.abs(along - RaceZone.GateX) < 1 then
			continue -- the gate to the race zone
		end
		local depth = side.Sign * (YARD_HALF + 4.5)
		local position = if side.Axis == "X" then Vector3.new(along, 0, depth) else Vector3.new(depth, 0, along)
		local cf = CFrame.new(position) * (if side.Axis == "X" then CFrame.new() else yaw(90))
		Prefabs.Container(boundary, cf, wallColors[(wallIndex % #wallColors) + 1], "WallContainer")
		if wallIndex % 5 == 0 then
			Prefabs.Container(boundary, cf * CFrame.new(0, 9, 0) * yaw(4), wallColors[((wallIndex + 3) % #wallColors) + 1], "WallContainer")
		end
	end

	-- Invisible wall on the inner face: keeps players and thrown junk inside the yard.
	local wallCenter = side.Sign * (YARD_HALF + 1)
	local runs = { { -YARD_HALF - 2, YARD_HALF + 2 } }
	if side.Axis == "X" and side.Sign == -1 then -- leave the race gate open
		runs = {
			{ -YARD_HALF - 2, RaceZone.GateX - RaceZone.GateHalf },
			{ RaceZone.GateX + RaceZone.GateHalf, YARD_HALF + 2 },
		}
	end
	for _, run in runs do
		local middle, length = (run[1] + run[2]) / 2, run[2] - run[1]
		Part(boundary, {
			Name = "Barrier",
			Size = if side.Axis == "X" then Vector3.new(length, 120, 2) else Vector3.new(2, 120, length),
			CFrame = CFrame.new(if side.Axis == "X" then Vector3.new(middle, 60, wallCenter) else Vector3.new(wallCenter, 60, middle)),
			Transparency = 1,
			CastShadow = false,
		})
	end

	-- Backdrop pines outside the wall.
	local treeCount = 13
	for index = 0, treeCount - 1 do
		local along = -YARD_HALF + 20 + index * ((YARD_HALF * 2 - 40) / (treeCount - 1))
		if side.Axis == "X" and side.Sign == -1 and math.abs(along - RaceZone.GateX) < 24 then
			continue -- keep the race gate clear
		end
		local depth = side.Sign * (YARD_HALF + 20 + (index % 2) * 6)
		local position = if side.Axis == "X" then Vector3.new(along, 0, depth) else Vector3.new(depth, 0, along)
		Prefabs.Pine(boundary, CFrame.new(position) * yaw(index * 23), 1.15 + (index % 3) * 0.15)
	end
end

RaceZone.Build(map)
Plaza.Build(map)

-- Small parts cast no shadow: nobody sees them, but phones draw every one of them again.
local SMALL = 5
for _, descendant in map:GetDescendants() do
	if descendant:IsA("BasePart") then
		local size = descendant.Size
		if math.max(size.X, size.Y, size.Z) < SMALL then
			descendant.CastShadow = false
		end
	end
end

---------------------------------------------------------------------------------------------
-- Write
---------------------------------------------------------------------------------------------

fs.writeDir("src/map")
fs.writeFile(OUTPUT, roblox.serializeModel({ map }))

-- The personal machine template (ServerStorage.Assets.RecyclingMachine). MachineService clones
-- it onto each player's plot; its pivot is the center of its base on the ground.
local MACHINE_OUTPUT = "src/assets/RecyclingMachine.rbxm"
local templateHolder = Instance.new("Folder")
local template = Prefabs.RecyclingMachine(templateHolder, CFrame.new(), nil)
template.Parent = nil
fs.writeDir("src/assets")
fs.writeFile(MACHINE_OUTPUT, roblox.serializeModel({ template }))
print(`[map] wrote {MACHINE_OUTPUT}`)
print(`[map] wrote {OUTPUT}: {Prefabs.GetPartCount()} parts`)
