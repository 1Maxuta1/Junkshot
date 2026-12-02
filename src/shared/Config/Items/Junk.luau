--!strict
--[[
	Junk: the everyday scrap lying around the yard (Category "Junk"). Mostly Common/Uncommon,
	a few Rare. Junk is the main crafting material and can be recycled, but it is never a
	recycling reward itself (RecyclePool = false).

	SpawnWeight is a relative chance WITHIN the item's rarity when the world spawns that rarity
	(the rarity itself is rolled from DropTables.WorldSpawn).
]]

local Types = require(script.Parent.Parent.Parent.Types)
local B = require(script.Parent.Builder)

local Block, Ball, Cylinder, M = B.Block, B.Ball, B.Cylinder, B.M
local UPRIGHT, V, rgb, part = B.UPRIGHT, B.V, B.rgb, B.part

local RARITY: { [string]: string } = {
	rusty_can = "Common",
	soda_bottle = "Common",
	old_tire = "Common",
	giant_fork = "Common",
	tin_bucket = "Common",
	wooden_crate = "Common",
	old_boot = "Common",
	pipe_segment = "Common",
	bike_wheel = "Common",
	paint_bucket = "Common",
	broken_toaster = "Uncommon",
	cracked_monitor = "Uncommon",
	rubber_duck = "Uncommon",
	bouncy_spring = "Uncommon",
	car_battery = "Uncommon",
	gear_wheel = "Uncommon",
	broken_lamp = "Uncommon",
	old_radio = "Uncommon",
	dented_trophy = "Rare",
	toxic_barrel = "Rare",
}

local function def(id: string, displayName: string, spawnWeight: number, parts: { Types.JunkPartSpec }): Types.ItemDefinition
	return {
		Id = id,
		DisplayName = displayName,
		Rarity = assert(RARITY[id], `[Items/Junk] no rarity for {id}`),
		Category = "Junk",
		Parts = parts,
		NaturalSpawn = true,
		SpawnWeight = spawnWeight,
		RecyclePool = false,
	}
end

return {
	def("rusty_can", "Rusty Can", 10, {
		part(Cylinder, V(1.5, 1.1, 1.1), rgb(163, 95, 52), Enum.Material.CorrodedMetal, nil, UPRIGHT),
	}),

	def("soda_bottle", "Soda Bottle", 10, {
		part(Cylinder, V(1.8, 0.8, 0.8), rgb(0, 170, 160), Enum.Material.Glass, nil, UPRIGHT),
		part(Cylinder, V(0.7, 0.4, 0.4), rgb(0, 170, 160), Enum.Material.Glass, V(0, 1.25, 0), UPRIGHT),
		part(Cylinder, V(0.2, 0.5, 0.5), rgb(230, 50, 60), Enum.Material.Plastic, V(0, 1.65, 0), UPRIGHT),
	}),

	def("old_tire", "Old Tire", 8, {
		part(Cylinder, V(0.9, 3, 3), rgb(40, 40, 46), Enum.Material.Slate, nil, UPRIGHT),
		part(Cylinder, V(0.95, 1.2, 1.2), rgb(200, 200, 205), Enum.Material.Metal, nil, UPRIGHT),
	}),

	def("broken_toaster", "Broken Toaster", 8, (function()
		-- A rounded chrome toaster: two slots (one burnt toast stuck, one half popped), lever,
		-- browning dial, scorch mark, a spring sticking out, feet and a frayed cord.
		local chrome, dark = rgb(205, 208, 218), rgb(34, 34, 40)
		local parts = {
			part(Block, V(1.4, 1.3, 1.2), chrome, M.Metal), -- body (root)
			part(Cylinder, V(1.2, 1.3, 1.3), chrome, M.Metal, V(-0.7, 0, 0), V(0, 90, 0)), -- rounded ends
			part(Cylinder, V(1.2, 1.3, 1.3), chrome, M.Metal, V(0.7, 0, 0), V(0, 90, 0)),
			part(Block, V(2.5, 0.14, 1.26), dark, M.SmoothPlastic, V(0, -0.62, 0)), -- base trim
			part(Block, V(1.5, 0.04, 0.22), dark, M.SmoothPlastic, V(0, 0.655, -0.25)), -- slots
			part(Block, V(1.5, 0.04, 0.22), dark, M.SmoothPlastic, V(0, 0.655, 0.25)),
			part(Block, V(1.1, 0.72, 0.14), rgb(92, 58, 34), M.Sand, V(-0.05, 0.7, -0.25), V(0, 0, 7)), -- burnt toast
			part(Block, V(1.0, 0.5, 0.13), rgb(214, 160, 90), M.Sand, V(0.1, 0.6, 0.25), V(-5, 0, -10)), -- half popped toast
			part(Block, V(0.08, 0.7, 0.05), dark, M.SmoothPlastic, V(0.55, 0.05, -0.61)), -- lever slot
			part(Block, V(0.32, 0.16, 0.24), rgb(220, 56, 50), M.SmoothPlastic, V(0.55, 0.15, -0.72)), -- lever
			part(Cylinder, V(0.08, 0.34, 0.34), dark, M.SmoothPlastic, V(-0.5, 0.05, -0.63), V(0, 90, 0)), -- dial
			part(Block, V(0.04, 0.14, 0.03), rgb(240, 240, 240), M.SmoothPlastic, V(-0.5, 0.11, -0.675), V(0, 0, -35)),
			part(Block, V(0.5, 0.36, 0.02), rgb(60, 52, 44), M.Slate, V(-0.05, 0.38, -0.605), V(0, 0, 12)), -- scorch
			part(Cylinder, V(0.05, 0.28, 0.28), chrome, M.Metal, V(0.85, 0.74, 0), B.UPRIGHT), -- broken spring
			part(Cylinder, V(0.05, 0.28, 0.28), chrome, M.Metal, V(0.88, 0.86, 0.02), V(8, 0, 96)),
			part(Cylinder, V(0.05, 0.28, 0.28), chrome, M.Metal, V(0.92, 0.98, 0.05), V(14, 0, 102)),
		}
		for _, x in { -0.95, 0.95 } do
			for _, z in { -0.42, 0.42 } do
				table.insert(parts, part(Block, V(0.22, 0.1, 0.22), dark, M.SmoothPlastic, V(x, -0.74, z)))
			end
		end
		B.join(parts, B.path({ V(-1.2, -0.45, 0.3), V(-1.55, -0.68, 0.55), V(-1.4, -0.75, 1.1), V(-0.9, -0.76, 1.3) }, 0.09, dark, M.SmoothPlastic))
		table.insert(parts, part(Block, V(0.24, 0.16, 0.3), dark, M.SmoothPlastic, V(-0.75, -0.74, 1.4))) -- plug
		return parts
	end)()),

	def("giant_fork", "Giant Fork", 6, {
		part(Block, V(0.35, 0.2, 2.6), rgb(190, 190, 200), Enum.Material.Metal),
		part(Block, V(1.3, 0.2, 0.4), rgb(190, 190, 200), Enum.Material.Metal, V(0, 0, -1.5)),
		part(Block, V(0.2, 0.2, 1.0), rgb(190, 190, 200), Enum.Material.Metal, V(-0.5, 0, -2.1)),
		part(Block, V(0.2, 0.2, 1.0), rgb(190, 190, 200), Enum.Material.Metal, V(0, 0, -2.1)),
		part(Block, V(0.2, 0.2, 1.0), rgb(190, 190, 200), Enum.Material.Metal, V(0.5, 0, -2.1)),
	}),

	def("cracked_monitor", "Cracked Monitor", 6, {
		part(Block, V(2.4, 1.9, 1.5), rgb(214, 204, 176), Enum.Material.Plastic),
		part(Block, V(2.0, 1.5, 0.1), rgb(25, 70, 80), Enum.Material.SmoothPlastic, V(0, 0.05, -0.8)),
		part(Block, V(1.0, 0.3, 1.0), rgb(190, 180, 150), Enum.Material.Plastic, V(0, -1.1, 0.1)),
	}),

	def("tin_bucket", "Tin Bucket", 9, (function()
		-- An open, tapered tin bucket: staves around a bottom, rolled rim, two hoops, rain water
		-- inside, handle ears and a wire handle with a wooden grip, a few rust patches.
		local tin, tinDark, wire, rust = rgb(130, 154, 178), rgb(92, 112, 134), rgb(70, 76, 90), rgb(150, 92, 56)
		local parts = {
			part(Cylinder, V(0.06, 1.48, 1.48), rgb(86, 122, 130), M.Glass, V(0, 0.15, 0), UPRIGHT), -- water (root)
			part(Cylinder, V(0.1, 1.36, 1.36), tinDark, M.Metal, V(0, -0.76, 0), UPRIGHT), -- bottom
		}
		local function ring(radius: number, y: number, size: Vector3, color: Color3)
			for i = 0, 11 do
				table.insert(parts, B.at(Block, size, color, M.Metal, CFrame.Angles(0, i * math.pi / 6, 0) * CFrame.new(radius, y, 0)))
			end
		end
		for i = 0, 11 do -- staves, leaning outwards
			table.insert(parts, B.at(Block, V(0.07, 1.63, 0.45), tin, M.Metal,
				CFrame.Angles(0, i * math.pi / 6, 0) * CFrame.new(0.775, 0, 0) * CFrame.Angles(0, 0, math.rad(-8.8))))
		end
		ring(0.91, 0.8, V(0.13, 0.13, 0.52), tinDark) -- rim
		ring(0.86, 0.38, V(0.08, 0.08, 0.5), tinDark) -- hoops
		ring(0.74, -0.38, V(0.08, 0.08, 0.43), tinDark)
		ring(0.66, -0.78, V(0.09, 0.12, 0.38), tinDark) -- foot
		for _, x in { -0.93, 0.93 } do
			table.insert(parts, part(Cylinder, V(0.12, 0.3, 0.3), wire, M.Metal, V(x, 0.62, 0))) -- ears
		end
		B.join(parts, B.path({ V(-0.98, 0.62, 0), V(-0.9, 1.15, 0), V(-0.45, 1.52, 0), V(0.45, 1.52, 0), V(0.9, 1.15, 0), V(0.98, 0.62, 0) }, 0.08, wire, M.Metal))
		table.insert(parts, B.tube(V(-0.38, 1.52, 0), V(0.38, 1.52, 0), 0.22, rgb(156, 106, 66), M.Wood))
		table.insert(parts, B.at(Block, V(0.03, 0.34, 0.26), rust, M.CorrodedMetal,
			CFrame.Angles(0, math.rad(90), 0) * CFrame.new(0.775, -0.1, 0.04) * CFrame.Angles(0, 0, math.rad(-8.8))))
		table.insert(parts, B.at(Block, V(0.03, 0.2, 0.18), rust, M.CorrodedMetal,
			CFrame.Angles(0, math.rad(150), 0) * CFrame.new(0.8, 0.1, -0.08) * CFrame.Angles(0, 0, math.rad(-8.8))))
		return parts
	end)()),

	def("wooden_crate", "Wooden Crate", 9, {
		part(Block, V(2, 2, 2), rgb(176, 130, 80), Enum.Material.WoodPlanks),
		part(Block, V(2.1, 0.25, 2.1), rgb(120, 85, 50), Enum.Material.Wood, V(0, 0.6, 0)),
		part(Block, V(2.1, 0.25, 2.1), rgb(120, 85, 50), Enum.Material.Wood, V(0, -0.6, 0)),
	}),

	def("old_boot", "Old Boot", 7, (function()
		-- A worn leather work boot: a rounded scuffed toe cap, the sole come loose at the front
		-- ("talking boot"), a stacked heel, welt stitching, laces through brass eyelets with one
		-- end hanging, the tongue sticking out, a padded collar, a pull loop, a patch and mud.
		local leather, leatherDark, scuff = rgb(112, 70, 40), rgb(78, 48, 28), rgb(150, 104, 66)
		local rubber, lace, brass, mud = rgb(40, 35, 32), rgb(214, 196, 150), rgb(176, 150, 90), rgb(92, 74, 52)
		local parts = {
			part(Block, V(1.0, 0.7, 1.5), leather, M.Leather, V(0, -0.12, -0.2)), -- foot (root)
			B.at(Block, V(0.98, 0.42, 1.0), leather, M.Leather, CFrame.new(0, 0.18, -0.42) * CFrame.Angles(math.rad(-18), 0, 0)), -- instep
			part(Ball, V(1.0, 0.78, 1.05), leatherDark, M.Leather, V(0, -0.14, -1.0)), -- toe cap
			part(Ball, V(0.5, 0.3, 0.4), scuff, M.Leather, V(0.15, 0.05, -1.32)), -- scuffed toe
			part(Block, V(1.0, 1.5, 0.95), leather, M.Leather, V(0, 0.62, 0.62), V(4, 0, 0)), -- shaft
			part(Block, V(1.1, 0.18, 1.04), leatherDark, M.Leather, V(0, 1.4, 0.66), V(4, 0, 0)), -- padded collar
			part(Block, V(0.08, 0.3, 0.18), leatherDark, M.Leather, V(0, 1.55, 1.12)), -- pull loop
			part(Block, V(0.48, 1.1, 0.1), scuff, M.Leather, V(0, 1.0, 0.1), V(-14, 0, 0)), -- tongue
			-- sole: welt with stitching, rubber sole, stacked heel, loose front flapping open
			part(Block, V(1.14, 0.1, 1.9), leatherDark, M.Leather, V(0, -0.47, 0.15)),
			part(Block, V(1.16, 0.03, 1.9), lace, M.Fabric, V(0, -0.43, 0.15)),
			part(Block, V(1.12, 0.18, 1.9), rubber, M.Rubber, V(0, -0.6, 0.15)),
			part(Block, V(1.08, 0.36, 0.72), rubber, M.Rubber, V(0, -0.58, 0.8)),
			part(Block, V(1.1, 0.06, 0.74), leatherDark, M.Leather, V(0, -0.42, 0.8)),
			B.at(Block, V(1.08, 0.14, 0.95), rubber, M.Rubber, CFrame.new(0, -0.62, -0.8) * CFrame.Angles(math.rad(14), 0, 0) * CFrame.new(0, 0, -0.42)),
			-- a patch sewn on the side, mud on the sole
			part(Block, V(0.04, 0.34, 0.42), rgb(70, 92, 60), M.Fabric, V(0.51, 0.3, 0.55), V(0, 0, 4)),
			part(Ball, V(0.3, 0.16, 0.5), mud, M.Slate, V(-0.4, -0.66, 0.3)),
			part(Ball, V(0.22, 0.12, 0.3), mud, M.Slate, V(0.35, -0.7, -0.3)),
		}
		-- eyelets and crossed laces up the front of the shaft and the instep
		for i = 0, 4 do
			local y, z = -0.05 + i * 0.32, 0.12 - math.max(0, 1 - i) * 0.28
			for _, x in { -0.3, 0.3 } do
				table.insert(parts, part(Cylinder, V(0.04, 0.1, 0.1), brass, M.Metal, V(x, y, z - 0.04), V(0, 90, 0)))
			end
			if i < 4 then
				table.insert(parts, part(Block, V(0.66, 0.05, 0.04), lace, M.Fabric, V(0, y + 0.16, z - 0.07), V(0, 0, if i % 2 == 0 then 24 else -24)))
			end
		end
		B.join(parts, B.path({ V(0.3, 1.25, 0.05), V(0.45, 1.05, -0.12), V(0.55, 0.6, -0.15), V(0.6, 0.3, -0.05) }, 0.05, lace, M.Fabric))
		B.join(parts, B.path({ V(-0.3, 1.25, 0.05), V(-0.2, 1.42, -0.1), V(0.05, 1.45, -0.08) }, 0.05, lace, M.Fabric))
		return parts
	end)()),

	def("rubber_duck", "Rubber Duck", 5, {
		part(Ball, V(1.8, 1.8, 1.8), rgb(255, 214, 0), Enum.Material.SmoothPlastic),
		part(Ball, V(1.1, 1.1, 1.1), rgb(255, 214, 0), Enum.Material.SmoothPlastic, V(0, 1.1, -0.5)),
		part(Block, V(0.6, 0.25, 0.5), rgb(255, 130, 0), Enum.Material.SmoothPlastic, V(0, 1.0, -1.15)),
	}),

	def("bouncy_spring", "Bouncy Spring", 5, (function()
		-- A real coil spring with flat end rings and shiny caps.
		local pink, steel = rgb(235, 55, 130), rgb(210, 216, 226)
		local parts = B.helix(-0.62, 0.62, 0.5, 4, 10, 0.18, pink, M.Metal)
		table.insert(parts, 1, table.remove(parts, 20) :: Types.JunkPartSpec) -- a middle piece is the root
		for _, y in { -0.72, 0.72 } do
			table.insert(parts, part(Cylinder, V(0.12, 1.2, 1.2), steel, M.Metal, V(0, y, 0), UPRIGHT))
			table.insert(parts, part(Cylinder, V(0.16, 0.6, 0.6), pink, M.SmoothPlastic, V(0, y, 0), UPRIGHT))
		end
		table.insert(parts, part(Cylinder, V(0.1, 0.24, 0.24), rgb(255, 210, 60), M.Neon, V(0, 0.82, 0), UPRIGHT))
		return parts
	end)()),

	def("pipe_segment", "Pipe Segment", 7, {
		part(Cylinder, V(3.2, 1.1, 1.1), rgb(110, 135, 110), Enum.Material.CorrodedMetal),
		part(Cylinder, V(0.3, 1.5, 1.5), rgb(90, 110, 90), Enum.Material.CorrodedMetal, V(1.4, 0, 0)),
		part(Cylinder, V(0.3, 1.5, 1.5), rgb(90, 110, 90), Enum.Material.CorrodedMetal, V(-1.4, 0, 0)),
	}),

	def("car_battery", "Car Battery", 4, (function()
		-- A used car battery: dark case with a blue label band and ribbed ends, a stepped lid with
		-- six vent caps, lead posts under red (+) and black (-) covers, a cut cable still clamped
		-- to each, a carrying strap, a charge eye and white-green crust on the plus post.
		local case, caseDark, blue, lead = rgb(44, 48, 56), rgb(30, 32, 38), rgb(30, 90, 200), rgb(150, 154, 160)
		local red, black, white = rgb(220, 44, 44), rgb(26, 26, 30), rgb(236, 238, 242)
		local parts = {
			part(Block, V(1.9, 1.1, 1.1), case, M.Plastic, V(0, -0.05, 0)), -- case (root)
			part(Block, V(1.94, 0.08, 1.14), caseDark, M.Plastic, V(0, -0.58, 0)), -- foot rim
			part(Block, V(1.92, 0.56, 1.12), blue, M.SmoothPlastic, V(0, -0.02, 0)), -- label band
			part(Block, V(0.9, 0.08, 0.02), white, M.SmoothPlastic, V(-0.3, 0.1, -0.565)), -- printed lines
			part(Block, V(0.6, 0.05, 0.02), white, M.SmoothPlastic, V(-0.45, -0.04, -0.565)),
			part(Block, V(0.3, 0.3, 0.02), rgb(255, 200, 40), M.SmoothPlastic, V(0.6, 0.0, -0.565), V(0, 0, 45)), -- warning sign
			part(Block, V(1.96, 0.12, 1.16), caseDark, M.Plastic, V(0, 0.56, 0)), -- lid
			part(Block, V(1.1, 0.1, 0.5), case, M.Plastic, V(0, 0.66, -0.15)), -- raised vent strip
			part(Cylinder, V(0.03, 0.16, 0.16), rgb(80, 220, 110), M.Glass, V(0.32, 0.72, 0.28), UPRIGHT), -- charge eye
		}
		for i = 0, 5 do
			table.insert(parts, part(Cylinder, V(0.06, 0.13, 0.13), black, M.Plastic, V(-0.45 + i * 0.18, 0.73, -0.15), UPRIGHT))
		end
		for _, x in { -0.98, 0.98 } do -- ribbed ends
			for i = -1, 1 do
				table.insert(parts, part(Block, V(0.04, 0.9, 0.08), caseDark, M.Plastic, V(x, -0.05, i * 0.32)))
			end
		end
		for _, post in { { -0.7, red }, { 0.7, black } } do
			local x, color = post[1] :: number, post[2] :: Color3
			table.insert(parts, part(Cylinder, V(0.2, 0.2, 0.2), lead, M.Metal, V(x, 0.72, 0.28), UPRIGHT)) -- post
			table.insert(parts, part(Block, V(0.32, 0.14, 0.3), color, M.Plastic, V(x, 0.84, 0.28))) -- clamp
			table.insert(parts, part(Cylinder, V(0.04, 0.12, 0.12), lead, M.Metal, V(x, 0.84, 0.13), V(0, 90, 0))) -- clamp bolt
			B.join(parts, B.path({ V(x, 0.86, 0.43), V(x * 1.05, 0.9, 0.7), V(x * 1.25, 0.6, 0.85), V(x * 1.35, 0.2, 0.8) }, 0.12, color, M.Rubber))
			table.insert(parts, part(Cylinder, V(0.04, 0.08, 0.08), rgb(214, 128, 70), M.Metal, V(x * 1.36, 0.12, 0.8), UPRIGHT)) -- cut copper
		end
		-- + and - signs on the lid
		table.insert(parts, part(Block, V(0.2, 0.02, 0.05), red, M.SmoothPlastic, V(-0.4, 0.63, 0.35)))
		table.insert(parts, part(Block, V(0.05, 0.02, 0.2), red, M.SmoothPlastic, V(-0.4, 0.63, 0.35)))
		table.insert(parts, part(Block, V(0.2, 0.02, 0.05), white, M.SmoothPlastic, V(0.4, 0.63, 0.35)))
		-- crust on the plus post
		table.insert(parts, part(Ball, V(0.18, 0.1, 0.16), rgb(206, 236, 210), M.Sand, V(-0.6, 0.79, 0.38)))
		table.insert(parts, part(Ball, V(0.12, 0.08, 0.12), rgb(150, 210, 170), M.Sand, V(-0.82, 0.78, 0.2)))
		-- a carrying strap lying across the lid
		B.join(parts, B.path({ V(-0.98, 0.3, -0.35), V(-0.9, 0.66, -0.38), V(-0.3, 0.78, -0.42), V(0.3, 0.78, -0.42), V(0.9, 0.66, -0.38), V(0.98, 0.3, -0.35) }, 0.07, black, M.Plastic))
		return parts
	end)()),

	def("gear_wheel", "Gear Wheel", 6, {
		part(Cylinder, V(0.5, 2.4, 2.4), rgb(255, 170, 40), Enum.Material.Metal, nil, UPRIGHT),
		part(Cylinder, V(0.7, 0.9, 0.9), rgb(60, 60, 70), Enum.Material.Metal, nil, UPRIGHT),
		part(Block, V(0.6, 0.5, 0.6), rgb(255, 170, 40), Enum.Material.Metal, V(1.3, 0, 0)),
		part(Block, V(0.6, 0.5, 0.6), rgb(255, 170, 40), Enum.Material.Metal, V(-1.3, 0, 0)),
		part(Block, V(0.6, 0.5, 0.6), rgb(255, 170, 40), Enum.Material.Metal, V(0, 0, 1.3)),
		part(Block, V(0.6, 0.5, 0.6), rgb(255, 170, 40), Enum.Material.Metal, V(0, 0, -1.3)),
	}),

	def("broken_lamp", "Broken Lamp", 5, {
		part(Cylinder, V(1.8, 0.25, 0.25), rgb(150, 150, 160), Enum.Material.Metal, nil, UPRIGHT),
		part(Cylinder, V(0.3, 1.1, 1.1), rgb(90, 90, 100), Enum.Material.Metal, V(0, -1.0, 0), UPRIGHT),
		part(Cylinder, V(1.0, 1.8, 1.8), rgb(255, 200, 120), Enum.Material.Fabric, V(0, 1.2, 0), UPRIGHT),
	}),

	def("old_radio", "Old Radio", 5, {
		part(Block, V(2.4, 1.5, 0.9), rgb(205, 70, 55), Enum.Material.Plastic),
		part(Block, V(1.0, 1.1, 0.1), rgb(40, 40, 45), Enum.Material.Slate, V(-0.55, 0, -0.5)),
		part(Cylinder, V(0.2, 0.45, 0.45), rgb(240, 230, 200), Enum.Material.Plastic, V(0.7, 0.2, -0.5), V(0, 90, 0)),
		part(Cylinder, V(1.6, 0.12, 0.12), rgb(200, 200, 210), Enum.Material.Metal, V(0.9, 1.3, 0), V(0, 0, 60)),
	}),

	def("bike_wheel", "Bike Wheel", 5, (function()
		-- A real bicycle wheel: hub, axle, crossed spokes, a silver rim and a knobbly tyre
		-- (the wheel stands in the Y-Z plane, the axle along X).
		local rubber, steel, chrome = rgb(34, 34, 40), rgb(176, 184, 196), rgb(222, 228, 236)
		local parts = {
			part(Cylinder, V(0.5, 0.42, 0.42), chrome, M.Metal), -- hub (root)
			part(Cylinder, V(0.9, 0.13, 0.13), steel, M.Metal), -- axle
			part(Cylinder, V(0.08, 0.62, 0.62), steel, M.Metal, V(-0.2, 0, 0)), -- spoke flanges
			part(Cylinder, V(0.08, 0.62, 0.62), steel, M.Metal, V(0.2, 0, 0)),
		}
		for i = 0, 11 do
			local turn = CFrame.Angles(i * math.pi / 6, 0, 0)
			table.insert(parts, B.at(Block, V(0.34, 0.24, 0.8), rubber, M.Slate, turn * CFrame.new(0, 1.4, 0))) -- tyre
			table.insert(parts, B.at(Block, V(0.2, 0.12, 0.66), steel, M.Metal, turn * CFrame.new(0, 1.22, 0))) -- rim
		end
		for i = 0, 7 do -- 8 bars through the hub = 16 spokes, the two flanges crossing
			local x = if i % 2 == 0 then -0.12 else 0.12
			table.insert(parts, B.at(Block, V(0.04, 2.36, 0.04), chrome, M.Metal, CFrame.new(x, 0, 0) * CFrame.Angles(i * math.pi / 8 + 0.1, 0, 0)))
		end
		table.insert(parts, B.at(Block, V(0.08, 0.2, 0.08), chrome, M.Metal, CFrame.Angles(0.26, 0, 0) * CFrame.new(0, 1.08, 0))) -- valve
		table.insert(parts, B.at(Block, V(0.06, 0.34, 0.14), rgb(255, 140, 30), M.SmoothPlastic, CFrame.Angles(2.2, 0, 0) * CFrame.new(0.13, 0.8, 0))) -- reflector
		return parts
	end)()),

	def("paint_bucket", "Paint Bucket", 7, {
		part(Cylinder, V(1.5, 1.5, 1.5), rgb(235, 235, 235), Enum.Material.Metal, nil, UPRIGHT),
		part(Cylinder, V(0.15, 1.3, 1.3), rgb(255, 60, 160), Enum.Material.SmoothPlastic, V(0, 0.7, 0), UPRIGHT),
	}),

	def("dented_trophy", "Dented Trophy", 3, (function()
		-- A tarnished cup that has seen better days: leaning bowl with a dent and scratches, one
		-- handle bent and broken off at the bottom, a chipped base and a crooked plaque.
		local gold, dull, shade, wood = rgb(224, 176, 40), rgb(190, 146, 36), rgb(138, 102, 28), rgb(80, 55, 35)
		local lean = CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(-6)) -- the cup leans
		local function cup(size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?): Types.JunkPartSpec
			return B.at(shape or Cylinder, size, color, M.Metal, lean * offset)
		end
		local up = CFrame.Angles(0, 0, math.pi / 2)
		local parts = {
			cup(V(0.8, 1.18, 1.18), CFrame.new(0, 0.7, 0) * up, gold), -- bowl (root)
			cup(V(1.18, 1.18, 1.18), CFrame.new(0, 0.38, 0), dull, Ball),
			cup(V(0.11, 1.32, 1.32), CFrame.new(0, 1.1, 0) * up, gold), -- rim
			cup(V(0.06, 1.04, 1.04), CFrame.new(0, 1.15, 0) * up, shade), -- inside
			cup(V(0.45, 0.26, 0.26), CFrame.new(0, -0.35, 0) * up, gold), -- stem
			cup(V(0.38, 0.38, 0.38), CFrame.new(0, -0.3, 0), dull, Ball),
			cup(V(0.1, 0.72, 0.72), CFrame.new(0, -0.55, 0) * up, gold),
			-- the dent: a flattened, darker patch with creases
			cup(V(0.5, 0.42, 0.07), CFrame.new(0.2, 0.62, -0.57) * CFrame.Angles(0, math.rad(-18), math.rad(20)), shade, Block),
			cup(V(0.44, 0.05, 0.05), CFrame.new(0.24, 0.78, -0.59) * CFrame.Angles(0, 0, math.rad(-32)), gold, Block),
			cup(V(0.34, 0.04, 0.05), CFrame.new(0.14, 0.52, -0.62) * CFrame.Angles(0, 0, math.rad(48)), dull, Block),
			-- scratches
			cup(V(0.4, 0.025, 0.03), CFrame.new(-0.26, 0.8, -0.56) * CFrame.Angles(0, math.rad(26), math.rad(24)), rgb(255, 232, 160), Block),
			cup(V(0.26, 0.025, 0.03), CFrame.new(-0.3, 0.55, -0.54) * CFrame.Angles(0, math.rad(30), math.rad(36)), rgb(255, 232, 160), Block),
			part(Block, V(1.3, 0.38, 1.3), wood, M.Wood, V(0, -0.86, 0)), -- base
			part(Block, V(1.0, 0.16, 1.0), rgb(104, 72, 46), M.Wood, V(0, -0.62, 0)),
			part(Block, V(0.3, 0.22, 0.12), rgb(188, 146, 100), M.Wood, V(0.52, -0.74, -0.62), V(0, 0, 28)), -- chip
			part(Block, V(0.62, 0.2, 0.04), gold, M.Metal, V(-0.08, -0.87, -0.67), V(0, 0, -9)), -- plaque
			part(Block, V(0.4, 0.03, 0.045), shade, M.Metal, V(-0.09, -0.85, -0.675), V(0, 0, -9)),
			part(Ball, V(0.07, 0.07, 0.07), shade, M.Metal, V(-0.34, -0.83, -0.69)),
		}
		-- left handle whole, right one bent outwards and torn off below
		for _, segment in { { V(-0.55, 0.98, 0), V(-0.96, 0.9, 0) }, { V(-0.96, 0.9, 0), V(-1.0, 0.45, 0) }, { V(-1.0, 0.45, 0), V(-0.52, 0.28, 0) },
			{ V(0.55, 0.98, 0), V(0.98, 1.06, 0.12) }, { V(0.98, 1.06, 0.12), V(1.2, 0.72, 0.26) }, { V(1.2, 0.72, 0.26), V(1.05, 0.5, 0.3) } } do
			table.insert(parts, B.tube(lean:PointToWorldSpace(segment[1]), lean:PointToWorldSpace(segment[2]), 0.12, dull, M.Metal))
		end
		return parts
	end)()),

	def("toxic_barrel", "Toxic Barrel", 3, {
		-- Drum with rolled rims, hoops, a yellow hazard band, lid, bung and glowing ooze.
		part(Cylinder, V(2.4, 1.86, 1.86), rgb(60, 200, 90), Enum.Material.Metal, nil, UPRIGHT),
		part(Cylinder, V(0.16, 1.94, 1.94), rgb(40, 40, 45), Enum.Material.Metal, V(0, 1.12, 0), UPRIGHT),
		part(Cylinder, V(0.16, 1.94, 1.94), rgb(40, 40, 45), Enum.Material.Metal, V(0, -1.12, 0), UPRIGHT),
		part(Cylinder, V(0.14, 1.96, 1.96), rgb(40, 40, 45), Enum.Material.Metal, V(0, 0.62, 0), UPRIGHT),
		part(Cylinder, V(0.14, 1.96, 1.96), rgb(40, 40, 45), Enum.Material.Metal, V(0, -0.62, 0), UPRIGHT),
		part(Cylinder, V(0.5, 1.9, 1.9), rgb(255, 204, 48), Enum.Material.SmoothPlastic, V(0, 0, 0), UPRIGHT),
		part(Cylinder, V(0.06, 1.6, 1.6), rgb(36, 120, 60), Enum.Material.Metal, V(0, 1.22, 0), UPRIGHT),
		part(Cylinder, V(0.14, 0.32, 0.32), rgb(176, 188, 204), Enum.Material.Metal, V(0.45, 1.28, 0.2), UPRIGHT),
		part(Ball, V(0.5, 0.3, 0.5), rgb(120, 255, 90), Enum.Material.Neon, V(-0.35, 1.22, -0.3)),
		part(Block, V(0.22, 0.7, 0.08), rgb(120, 255, 90), Enum.Material.Neon, V(-0.55, 0.85, -0.74)),
	}),
}
