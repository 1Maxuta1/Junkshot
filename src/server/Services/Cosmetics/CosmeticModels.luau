--!strict
--[[
	CosmeticModels: placeholder models of cosmetics, built from Parts (stylised, lightweight,
	no physics: everything is Massless / non-colliding / non-queryable).

	  Backpack / ToolSkin   built around the origin = the attachment point on the character's
	                        back; CosmeticsService welds them to the torso.
	  Companion             pivot = its feet; anchored, animated by every client locally.
]]

local CosmeticModels = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function part(model: Model, name: string, shape: Enum.PartType, size: Vector3, position: Vector3, color: Color3, material: Enum.Material?, rotation: Vector3?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	local r = rotation or Vector3.zero
	p.CFrame = CFrame.new(position) * CFrame.Angles(math.rad(r.X), math.rad(r.Y), math.rad(r.Z))
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local B, C, S = Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Ball
local V = Vector3.new
local M = Enum.Material

-- Marks a part for client/CompanionController.
local function moves(p: Part, kind: string, joint: Vector3?, order: number?): Part
	p:SetAttribute("Anim", kind)
	p:SetAttribute("Joint", joint)
	p:SetAttribute("Order", order)
	return p
end

local function sparkle(p: Part, color: Color3, rate: number, size: number, fall: number?)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.Rate = rate
	e.Lifetime = NumberRange.new(0.7, 1.3)
	e.Speed = NumberRange.new(0.3, 1)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, fall or 0, 0)
	e.Size = NumberSequence.new(size, 0)
	e.LightEmission = 1
	e.Parent = p
end

local function glow(p: Part, color: Color3, range: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = 0.8
	light.Shadows = false
	light.Parent = p
end

local ORANGE, ORANGE_DARK = rgb(255, 150, 30), rgb(214, 110, 20)
local BLUE, BLUE_DARK, ICE = rgb(70, 160, 230), rgb(40, 100, 170), rgb(180, 230, 255)
local SNOW, STEEL, DARK = rgb(250, 252, 255), rgb(200, 206, 214), rgb(44, 50, 68)
local LEATHER, GOLD = rgb(122, 82, 52), rgb(255, 205, 50)

local builders: { [string]: (model: Model) -> BasePart } = {
	-- Orange scrapper backpack: rounded body, front and side pockets with zippers, a blue flap
	-- with buckles under a snow cap and icicles, a bedroll, shoulder straps, a mug and a lantern.
	-- The back of the torso is at z = +0.5; the pack sits behind it.
	FrostyBackpack = function(model)
		local body = part(model, "Body", B, V(1.5, 1.75, 0.78), V(0, -0.05, 0.94), ORANGE, M.Fabric)
		for _, x in { -0.75, 0.75 } do -- rounded sides and side pockets
			part(model, "Side", C, V(1.75, 0.5, 0.78), V(x, -0.05, 0.94), ORANGE, M.Fabric, V(0, 0, 90))
			part(model, "SidePocket", B, V(0.3, 0.75, 0.55), V(x * 1.38, -0.4, 0.94), ORANGE_DARK, M.Fabric)
			part(model, "SideFlap", B, V(0.34, 0.14, 0.6), V(x * 1.38, 0.0, 0.94), BLUE, M.Fabric)
		end
		part(model, "Pocket", B, V(1.2, 0.72, 0.24), V(0, -0.45, 1.44), ORANGE_DARK, M.Fabric)
		part(model, "PocketFlap", B, V(1.26, 0.16, 0.28), V(0, -0.08, 1.45), BLUE_DARK, M.Fabric)
		part(model, "Zipper", B, V(0.95, 0.04, 0.04), V(0, -0.3, 1.58), STEEL, M.Metal)
		part(model, "ZipperPull", B, V(0.08, 0.2, 0.04), V(0.46, -0.42, 1.59), GOLD, M.Metal)
		part(model, "Flap", B, V(1.78, 0.34, 0.95), V(0, 0.86, 0.96), BLUE, M.Fabric)
		part(model, "FlapFront", B, V(1.78, 0.42, 0.1), V(0, 0.55, 1.4), BLUE, M.Fabric)
		for _, x in { -0.45, 0.45 } do
			part(model, "Strap", B, V(0.2, 0.75, 0.06), V(x, 0.42, 1.47), LEATHER, M.Leather)
			part(model, "Buckle", B, V(0.28, 0.2, 0.07), V(x, 0.12, 1.5), GOLD, M.Metal)
			part(model, "BuckleHole", B, V(0.12, 0.08, 0.08), V(x, 0.12, 1.51), LEATHER, M.Leather)
			-- shoulder straps over the torso
			part(model, "ShoulderTop", B, V(0.26, 0.1, 1.2), V(x * 1.35, 0.84, 0.0), LEATHER, M.Leather)
			part(model, "ShoulderFront", B, V(0.26, 1.15, 0.08), V(x * 1.35, 0.3, -0.56), LEATHER, M.Leather)
			part(model, "Clip", B, V(0.32, 0.18, 0.1), V(x * 1.35, 0.05, -0.58), STEEL, M.Metal)
		end
		part(model, "Snow", B, V(1.82, 0.16, 0.98), V(0, 1.09, 0.96), SNOW, M.Snow)
		for index, x in { -0.6, -0.1, 0.45 } do
			part(model, "Clump", S, V(0.45, 0.45, 0.45), V(x, 1.12, 0.95 + (index - 2) * 0.12), SNOW, M.Snow)
		end
		for index, x in { -0.75, -0.55, -0.2, 0.25, 0.68 } do
			local length = 0.18 + (index % 3) * 0.09
			part(model, "Icicle", B, V(0.07, length, 0.07), V(x, 0.34 - length / 2, 1.43), ICE, M.Ice, V(0, 45, 0))
		end
		part(model, "Roll", C, V(1.85, 0.52, 0.52), V(0, -1.14, 0.98), rgb(176, 120, 64), M.Fabric)
		for _, x in { -0.93, 0.93 } do
			part(model, "RollEnd", C, V(0.06, 0.34, 0.34), V(x, -1.14, 0.98), rgb(222, 180, 128), M.Fabric)
		end
		for _, x in { -0.55, 0.55 } do
			part(model, "RollStrap", C, V(0.14, 0.58, 0.58), V(x, -1.14, 0.98), LEATHER, M.Leather)
		end
		-- a snowflake badge, a mug and a lantern
		for _, turn in { 0, 60, 120 } do
			part(model, "Flake", B, V(0.46, 0.06, 0.04), V(-0.12, -0.55, 1.58), SNOW, M.Neon, V(0, 0, turn))
		end
		part(model, "Mug", C, V(0.34, 0.28, 0.28), V(-1.3, -0.75, 1.2), STEEL, M.Metal, V(0, 0, 90))
		part(model, "MugHandle", B, V(0.16, 0.2, 0.05), V(-1.48, -0.75, 1.2), STEEL, M.Metal)
		part(model, "LanternTop", B, V(0.3, 0.07, 0.3), V(1.3, 0.45, 1.2), DARK, M.Metal)
		local lantern = part(model, "Lantern", S, V(0.3, 0.3, 0.3), V(1.3, 0.25, 1.2), rgb(255, 214, 130), M.Neon)
		glow(lantern, rgb(255, 200, 120), 9)
		sparkle(lantern, rgb(220, 240, 255), 3, 0.2, -2)
		part(model, "LanternBase", B, V(0.3, 0.07, 0.3), V(1.3, 0.06, 1.2), DARK, M.Metal)
		return body
	end,
	-- Icy shovel strapped diagonally across the back: a layered ice blade with a snowflake and
	-- frost spikes, a wrapped shaft with glowing rings and a D-shaped grip.
	FrostbiteShovel = function(model)
		local tilt = CFrame.new(0, 0, 1.62) * CFrame.Angles(0, 0, math.rad(-30)) -- +Y runs up the shaft
		local function on(name: string, shape: Enum.PartType, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?): Part
			local p = part(model, name, shape, size, V(0, 0, 0), color, material)
			p.CFrame = tilt * offset
			return p
		end
		local up = CFrame.Angles(0, 0, math.pi / 2)
		local handle = on("Handle", C, V(2.9, 0.2, 0.2), up, rgb(200, 230, 255), M.Metal)
		for _, y in { -0.75, -0.55, -0.35 } do
			on("Wrap", C, V(0.12, 0.25, 0.25), CFrame.new(0, y, 0) * up, BLUE_DARK, M.Fabric)
		end
		for _, y in { 0.35, 0.8 } do
			on("Ring", C, V(0.08, 0.28, 0.28), CFrame.new(0, y, 0) * up, rgb(120, 230, 255), M.Neon)
		end
		-- grip
		on("GripBar", C, V(0.7, 0.18, 0.18), CFrame.new(0, -1.9, 0), BLUE, nil)
		for _, x in { -0.3, 0.3 } do
			on("GripSide", B, V(0.14, 0.45, 0.16), CFrame.new(x * 0.9, -1.66, 0) * CFrame.Angles(0, 0, math.rad(x * 80)), BLUE, nil)
		end
		on("GripNeck", C, V(0.16, 0.3, 0.3), CFrame.new(0, -1.45, 0) * up, STEEL, M.Metal)
		-- blade
		on("Socket", C, V(0.4, 0.34, 0.34), CFrame.new(0, 1.4, 0) * up, STEEL, M.Metal)
		on("Blade", B, V(1.05, 0.85, 0.14), CFrame.new(0, 1.98, 0), rgb(140, 220, 255), M.Ice)
		on("BladeEdgeL", B, V(0.12, 0.9, 0.22), CFrame.new(-0.55, 1.98, 0), SNOW, M.Metal)
		on("BladeEdgeR", B, V(0.12, 0.9, 0.22), CFrame.new(0.55, 1.98, 0), SNOW, M.Metal)
		on("BladeTip", B, V(0.74, 0.74, 0.1), CFrame.new(0, 2.38, 0) * CFrame.Angles(0, 0, math.rad(45)), rgb(170, 232, 255), M.Ice)
		on("Spine", B, V(0.14, 0.75, 0.2), CFrame.new(0, 1.85, 0), BLUE, nil)
		for _, turn in { 0, 60, 120 } do
			on("Flake", B, V(0.5, 0.06, 0.04), CFrame.new(0, 2.08, 0.1) * CFrame.Angles(0, 0, math.rad(turn)), SNOW, M.Neon)
		end
		for _, x in { -0.42, 0.42 } do
			on("Spike", B, V(0.16, 0.5, 0.12), CFrame.new(x * 1.45, 1.62, 0) * CFrame.Angles(0, 0, math.rad(x * 90)), ICE, M.Ice)
		end
		local frost = on("Frost", B, V(1.15, 0.14, 0.2), CFrame.new(0, 1.55, 0), SNOW, M.Snow)
		sparkle(frost, rgb(190, 235, 255), 8, 0.28, -3)
		glow(frost, rgb(120, 210, 255), 7)
		return handle
	end,
	-- Snowbot: a round metal body with a chest panel, a head with a visor and two bright eyes,
	-- a knitted hat with a pompom, a red scarf, jointed arms with mittens and little boots.
	Snowbot = function(model)
		local shell, joint, red = rgb(214, 224, 240), rgb(90, 94, 104), rgb(230, 70, 76)
		local body = part(model, "Body", S, V(1.7, 1.7, 1.7), V(0, 1.45, 0), shell, M.Metal)
		part(model, "Panel", B, V(0.95, 0.62, 0.16), V(0, 1.28, -0.8), BLUE)
		part(model, "PanelRim", B, V(1.05, 0.72, 0.12), V(0, 1.28, -0.76), STEEL, M.Metal)
		for index, color in { rgb(255, 90, 90), GOLD, rgb(110, 255, 150) } do
			part(model, "Button", S, V(0.16, 0.16, 0.16), V((index - 2) * 0.27, 1.15, -0.9), color, M.Neon)
		end
		part(model, "Gauge", B, V(0.6, 0.1, 0.04), V(0, 1.45, -0.89), rgb(120, 230, 255), M.Neon)
		part(model, "Head", S, V(1.25, 1.25, 1.25), V(0, 2.55, 0), shell, M.Metal)
		part(model, "Visor", B, V(0.9, 0.46, 0.18), V(0, 2.6, -0.56), DARK)
		for _, x in { -0.22, 0.22 } do
			moves(part(model, "Eye", S, V(0.24, 0.24, 0.24), V(x, 2.65, -0.64), rgb(120, 230, 255), M.Neon), "Blink")
			part(model, "Cheek", S, V(0.14, 0.14, 0.14), V(x * 2.1, 2.4, -0.55), rgb(255, 150, 170))
		end
		part(model, "Smile", B, V(0.24, 0.05, 0.04), V(0, 2.46, -0.66), rgb(120, 230, 255), M.Neon)
		for _, x in { -0.64, 0.64 } do
			part(model, "Ear", C, V(0.18, 0.42, 0.42), V(x, 2.55, 0), BLUE)
			part(model, "EarBolt", C, V(0.22, 0.16, 0.16), V(x * 1.04, 2.55, 0), STEEL, M.Metal)
		end
		-- hat
		part(model, "HatBrim", C, V(0.2, 1.2, 1.2), V(0, 3.02, 0), BLUE, M.Fabric, V(0, 0, 90))
		part(model, "HatBand", C, V(0.08, 1.23, 1.23), V(0, 3.02, 0), SNOW, M.Fabric, V(0, 0, 90))
		part(model, "Hat", C, V(0.35, 0.9, 0.9), V(0, 3.26, 0), BLUE, M.Fabric, V(0, 0, 90))
		part(model, "HatTop", C, V(0.2, 0.55, 0.55), V(0, 3.5, 0), BLUE, M.Fabric, V(0, 0, 90))
		local pompom = moves(part(model, "Pompom", S, V(0.46, 0.46, 0.46), V(0, 3.76, 0), SNOW, M.Snow), "Bounce")
		sparkle(pompom, SNOW, 5, 0.22, -2.5)
		part(model, "Antenna", C, V(0.6, 0.08, 0.08), V(0.6, 3.35, 0), STEEL, M.Metal, V(0, 0, 65))
		part(model, "Tip", S, V(0.22, 0.22, 0.22), V(0.74, 3.64, 0), GOLD, M.Neon)
		-- scarf
		part(model, "Scarf", C, V(0.26, 1.2, 1.2), V(0, 2.04, 0), red, M.Fabric, V(0, 0, 90))
		part(model, "ScarfStripe", C, V(0.07, 1.23, 1.23), V(0, 2.04, 0), SNOW, M.Fabric, V(0, 0, 90))
		part(model, "ScarfTail", B, V(0.3, 0.7, 0.1), V(0.36, 1.78, -0.82), red, M.Fabric, V(0, 0, 14))
		part(model, "ScarfFringe", B, V(0.32, 0.1, 0.12), V(0.45, 1.42, -0.83), SNOW, M.Fabric, V(0, 0, 14))
		for _, side in { -1, 1 } do
			part(model, "Shoulder", S, V(0.4, 0.4, 0.4), V(side * 0.86, 1.62, 0), joint, M.Metal)
			local shoulder, order = V(side * 0.86, 1.62, 0), if side < 0 then 0 else 1
			moves(part(model, "Arm", C, V(0.55, 0.22, 0.22), V(side * 1.08, 1.42, 0), shell, M.Metal, V(0, 0, side * -42)), "Wave", shoulder, order)
			moves(part(model, "Mitten", S, V(0.42, 0.42, 0.42), V(side * 1.3, 1.18, 0), red, M.Fabric), "Wave", shoulder, order)
			moves(part(model, "Thumb", S, V(0.2, 0.2, 0.2), V(side * 1.2, 1.28, -0.18), red, M.Fabric), "Wave", shoulder, order)
			part(model, "Leg", C, V(0.55, 0.32, 0.32), V(side * 0.42, 0.5, 0), joint, M.Metal, V(0, 0, 90))
			part(model, "Boot", B, V(0.52, 0.28, 0.72), V(side * 0.42, 0.18, -0.1), ORANGE)
			part(model, "BootCuff", B, V(0.58, 0.1, 0.5), V(side * 0.42, 0.36, 0), SNOW, M.Snow)
			part(model, "BootSole", B, V(0.56, 0.08, 0.76), V(side * 0.42, 0.04, -0.1), DARK, M.Slate)
		end
		part(model, "BackPack", B, V(0.8, 0.8, 0.35), V(0, 1.5, 0.85), STEEL, M.Metal)
		part(model, "BackGlow", B, V(0.5, 0.12, 0.05), V(0, 1.5, 1.04), rgb(120, 230, 255), M.Neon)
		return body
	end,
	-- Aurora Fox: white fur, violet and mint markings, blinking eyes, twitching ears, a long
	-- swaying tail that shines, a gem on the forehead and three crystals circling it.
	AuroraFox = function(model)
		local fur, soft, night = rgb(226, 242, 255), rgb(250, 253, 255), rgb(30, 36, 70)
		local mint, sky, violet = rgb(110, 255, 200), rgb(110, 200, 255), rgb(170, 115, 255)
		local body = part(model, "Body", B, V(0.95, 0.85, 1.2), V(0, 1.15, 0.15), fur)
		part(model, "Chest", S, V(1.1, 1.1, 1.1), V(0, 1.2, -0.4), fur)
		part(model, "Hips", S, V(1.05, 1.05, 1.05), V(0, 1.18, 0.72), fur)
		part(model, "ChestFur", S, V(0.78, 0.78, 0.78), V(0, 1.08, -0.68), soft)
		part(model, "ChestTuft", B, V(0.4, 0.4, 0.3), V(0, 0.86, -0.82), soft, nil, V(20, 0, 45))
		part(model, "Stripe", B, V(0.18, 0.08, 1.3), V(0, 1.62, 0.2), sky, M.Neon)
		for _, x in { -0.5, 0.5 } do
			part(model, "Mark", B, V(0.06, 0.14, 0.5), V(x, 1.28, 0.45), mint, M.Neon, V(25, 0, 0))
			part(model, "Mark", B, V(0.06, 0.12, 0.38), V(x, 1.05, 0.68), violet, M.Neon, V(25, 0, 0))
		end
		part(model, "Neck", C, V(0.6, 0.6, 0.6), V(0, 1.62, -0.62), fur, nil, V(0, 90, 55))
		part(model, "Head", S, V(1.05, 1.05, 1.05), V(0, 2.02, -0.85), fur)
		part(model, "Muzzle", B, V(0.46, 0.32, 0.5), V(0, 1.86, -1.38), soft)
		part(model, "Nose", S, V(0.18, 0.18, 0.18), V(0, 1.96, -1.65), night)
		part(model, "Mouth", B, V(0.16, 0.03, 0.04), V(0, 1.76, -1.64), night)
		for _, x in { -0.25, 0.25 } do
			moves(part(model, "Eye", S, V(0.2, 0.2, 0.2), V(x, 2.12, -1.31), sky, M.Neon), "Blink")
			part(model, "Brow", B, V(0.2, 0.04, 0.05), V(x, 2.28, -1.31), night, nil, V(0, 0, x * -50))
			part(model, "Cheek", B, V(0.34, 0.3, 0.26), V(x * 2.1, 1.9, -1.02), soft, nil, V(0, 0, 45))
		end
		for index, x in { -0.34, 0.34 } do
			local root = V(x, 2.4, -0.75)
			moves(part(model, "Ear", B, V(0.34, 0.56, 0.16), V(x * 1.12, 2.66, -0.74), fur, nil, V(0, 0, x * -55)), "Ear", root, index)
			moves(part(model, "EarInner", B, V(0.18, 0.36, 0.06), V(x * 1.12, 2.64, -0.84), violet, M.Neon, V(0, 0, x * -55)), "Ear", root, index)
			moves(part(model, "EarTip", B, V(0.16, 0.16, 0.18), V(x * 1.45, 2.94, -0.74), night, nil, V(0, 0, 45)), "Ear", root, index)
		end
		local gem = part(model, "Gem", B, V(0.2, 0.2, 0.1), V(0, 2.4, -1.28), mint, M.Neon, V(-25, 0, 45))
		glow(gem, mint, 10)
		part(model, "Collar", C, V(0.14, 0.82, 0.82), V(0, 1.55, -0.62), violet, M.Metal, V(0, 90, 55))
		part(model, "Pendant", S, V(0.22, 0.22, 0.22), V(0, 1.32, -0.98), mint, M.Neon)
		for _, x in { -0.34, 0.34 } do
			for _, z in { -0.5, 0.72 } do
				part(model, "Leg", C, V(0.72, 0.3, 0.3), V(x, 0.55, z), fur, nil, V(0, 0, 90))
				part(model, "Paw", S, V(0.38, 0.38, 0.38), V(x, 0.2, z - 0.06), soft)
				part(model, "Sock", C, V(0.1, 0.34, 0.34), V(x, 0.42, z), violet, nil, V(0, 0, 90))
				part(model, "Toes", B, V(0.24, 0.05, 0.08), V(x, 0.05, z - 0.2), sky, M.Neon)
			end
		end
		local joint = V(0, 1.3, 1.0)
		local tail = {
			{ 0.55, V(0, 1.45, 1.3), fur }, { 0.75, V(0, 1.68, 1.65), fur }, { 0.88, V(0, 1.98, 1.96), sky },
			{ 0.8, V(0, 2.34, 2.14), mint }, { 0.58, V(0, 2.68, 2.18), violet }, { 0.34, V(0, 2.94, 2.12), soft },
		}
		for index, segment in tail do
			local piece = moves(part(model, "Tail", S, V(segment[1], segment[1], segment[1]), segment[2], segment[3],
				if index >= 3 then M.Neon else M.SmoothPlastic), "Tail", joint, index - 1)
			if index == #tail then
				sparkle(piece, mint, 12, 0.35, -1)
				glow(piece, violet, 8)
			end
		end
		for index, color in { mint, sky, violet } do
			local a = index / 3 * math.pi * 2
			local crystal = moves(part(model, "Crystal", B, V(0.22, 0.42, 0.22), V(math.cos(a) * 1.5, 2.5, math.sin(a) * 1.5), color, M.Neon, V(0, 45, 18)), "Orbit", nil, index)
			sparkle(crystal, color, 2, 0.18)
		end
		return body
	end,
}

-- Builds a cosmetic model. `anchored` for companions (clients move them), false for things
-- welded to a character.
function CosmeticModels.Build(name: string, anchored: boolean): Model?
	local builder = builders[name]
	if builder == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = name
	local primary = builder(model)
	model.PrimaryPart = primary
	primary.PivotOffset = primary.CFrame:ToObjectSpace(CFrame.new())
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = anchored
		end
	end
	return model
end

return CosmeticModels
