--!strict
--[[
	CreatureModels: placeholder world-event creatures built from Parts (stylised, lightweight).

	Every creature model:
	  - pivot = its feet; PrimaryPart "Root" (invisible) carries the prompt and the billboard
	  - anchored, non-colliding, non-queryable, no shadows from small parts: no physics at all
	  - a "Loot" part (the rare item it carries) that glows in the reward rarity color
	  - a rarity ring on the ground, a thin light pillar (visible from far away) and a few slow
	    sparkles. Clients add the motion (client/CreatureController); nothing runs per frame here.
]]

local CreatureModels = {}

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
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local B, C, S = Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Ball
local V = Vector3.new
local M = Enum.Material

type Palette = {
	Fur: Color3, FurDark: Color3, Light: Color3, Dark: Color3,
	Brass: Color3, Lens: Color3, Scarf: Color3, Sack: Color3,
}

-- A junkyard fox (both foxes). Rounded body and hips, light chest ruff and muzzle, dark socks
-- and ear tips, shiny eyes, whiskers, welder's goggles pushed up on the head, a bandana, a
-- stitched patch, a big layered tail with a light tip, and a sack on its back with the glowing
-- loot gear sticking out. Feet at y = 0, facing -Z.
local function fox(model: Model, glow: Color3, palette: Palette)
	local fur, furDark, light, dark = palette.Fur, palette.FurDark, palette.Light, palette.Dark
	local brass, lens, scarf, sack = palette.Brass, palette.Lens, palette.Scarf, palette.Sack
	-- body
	part(model, "Body", S, V(1.8, 1.6, 3.0), V(0, 1.75, 0.2), fur)
	part(model, "Hips", S, V(1.75, 1.55, 1.6), V(0, 1.75, 0.95), fur)
	part(model, "Back", S, V(1.2, 0.5, 2.2), V(0, 2.42, 0.35), furDark)
	part(model, "Chest", S, V(1.35, 1.35, 1.0), V(0, 1.75, -1.05), light)
	part(model, "Ruff", S, V(1.5, 1.2, 1.1), V(0, 2.35, -1.15), fur)
	part(model, "Patch", B, V(0.06, 0.45, 0.5), V(0.86, 1.9, 0.5), rgb(120, 140, 170), M.Fabric, V(0, 0, 8))
	for _, y in { 1.75, 1.95, 2.1 } do
		part(model, "Stitch", B, V(0.07, 0.04, 0.18), V(0.89, y, 0.75), dark, nil, V(0, 0, 8))
	end
	-- head
	part(model, "Head", S, V(1.55, 1.35, 1.4), V(0, 2.85, -1.6), fur)
	for _, x in { -1, 1 } do
		part(model, "Cheek", S, V(0.75, 0.6, 0.7), V(x * 0.48, 2.55, -1.95), light)
		part(model, "Eye", S, V(0.28, 0.36, 0.14), V(x * 0.37, 3.0, -2.22), dark)
		part(model, "Shine", S, V(0.1, 0.1, 0.06), V(x * 0.32, 3.08, -2.3), rgb(255, 255, 255))
		part(model, "Ear", B, V(0.55, 0.85, 0.22), V(x * 0.55, 3.7, -1.45), fur, nil, V(0, 0, -x * 15))
		part(model, "EarInner", B, V(0.3, 0.55, 0.06), V(x * 0.54, 3.65, -1.58), light, nil, V(0, 0, -x * 15))
		part(model, "EarTip", B, V(0.42, 0.24, 0.24), V(x * 0.65, 4.04, -1.45), dark, nil, V(0, 0, -x * 15))
		part(model, "Whisker", B, V(0.55, 0.025, 0.025), V(x * 0.55, 2.6, -2.62), dark, nil, V(0, x * 12, x * 8))
		part(model, "Whisker", B, V(0.5, 0.025, 0.025), V(x * 0.55, 2.5, -2.6), dark, nil, V(0, x * 18, -x * 6))
		-- goggles pushed up on the forehead
		part(model, "GoggleRim", C, V(0.12, 0.46, 0.46), V(x * 0.3, 3.38, -2.02), dark, M.Metal, V(0, 90, 0))
		part(model, "GoggleLens", C, V(0.14, 0.36, 0.36), V(x * 0.3, 3.38, -2.03), lens, M.Glass, V(0, 90, 0))
		part(model, "GoggleStrap", B, V(0.12, 0.12, 0.9), V(x * 0.74, 3.3, -1.65), rgb(70, 50, 40), M.Fabric)
	end
	part(model, "GoggleBridge", B, V(0.22, 0.08, 0.08), V(0, 3.38, -2.06), brass, M.Metal)
	part(model, "Muzzle", B, V(0.62, 0.48, 0.8), V(0, 2.6, -2.4), light, nil, V(-8, 0, 0))
	part(model, "MuzzleTip", S, V(0.62, 0.48, 0.42), V(0, 2.58, -2.8), light)
	part(model, "Nose", S, V(0.28, 0.2, 0.2), V(0, 2.74, -3.0), dark)
	part(model, "Mouth", B, V(0.3, 0.03, 0.03), V(0, 2.42, -2.98), dark)
	-- bandana with its knot in front
	part(model, "Bandana", C, V(0.3, 1.45, 1.45), V(0, 2.15, -1.2), scarf, M.Fabric, V(0, 0, 90))
	part(model, "BandanaKnot", B, V(0.5, 0.5, 0.1), V(0, 1.9, -1.95), scarf, M.Fabric, V(0, 0, 45))
	-- legs: front straight, hind with a round thigh; black socks and paws
	for _, x in { -1, 1 } do
		part(model, "Leg", B, V(0.45, 0.8, 0.5), V(x * 0.55, 0.95, -0.85), fur)
		part(model, "Sock", B, V(0.43, 0.6, 0.48), V(x * 0.55, 0.32, -0.88), dark)
		part(model, "Paw", S, V(0.52, 0.26, 0.64), V(x * 0.55, 0.12, -1.0), dark)
		part(model, "Thigh", S, V(0.6, 1.0, 0.9), V(x * 0.62, 1.25, 1.15), fur)
		part(model, "Sock", B, V(0.42, 0.75, 0.46), V(x * 0.62, 0.42, 1.2), dark)
		part(model, "Paw", S, V(0.52, 0.26, 0.64), V(x * 0.62, 0.12, 1.08), dark)
	end
	-- a big bushy tail curling up, the last two puffs white
	for index, puff in { { 2.0, 1.75, 0.7 }, { 2.45, 2.3, 0.95 }, { 3.0, 2.75, 1.05 }, { 3.55, 3.0, 0.95 }, { 3.95, 3.05, 0.62 } } do
		part(model, "Tail", S, V(puff[3], puff[3], puff[3] * 1.15), V(0, puff[1], puff[2]), if index >= 4 then light else fur)
	end
	-- the loot it carries: a burlap sack on a strap, the glowing gear sticking out of it
	part(model, "Strap", B, V(1.9, 0.16, 0.42), V(0, 2.5, 0.2), rgb(120, 76, 40), M.Fabric)
	part(model, "Buckle", B, V(0.06, 0.22, 0.22), V(0.92, 2.2, 0.2), brass, M.Metal)
	part(model, "Sack", S, V(1.0, 0.85, 0.95), V(0, 2.85, 0.45), sack, M.Fabric)
	part(model, "SackTie", C, V(0.14, 0.55, 0.55), V(0, 3.25, 0.45), rgb(120, 90, 50), M.Fabric, V(0, 0, 90))
	local loot = part(model, "Loot", C, V(0.4, 1.3, 1.3), V(0, 3.7, 0.45), glow, M.Neon, V(0, 90, 0))
	for i = 0, 3 do
		part(model, "Tooth", B, V(0.36, 0.34, 1.65), V(0, 3.7, 0.45), glow, M.Neon, V(i * 45, 0, 0))
	end
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "Sparkles"
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(glow)
	sparkles.LightEmission = 0.4
	sparkles.Size = NumberSequence.new(0.35, 0)
	sparkles.Lifetime = NumberRange.new(0.8, 1.4)
	sparkles.Rate = 6
	sparkles.Speed = NumberRange.new(1, 2.5)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Parent = loot
end

-- Builders draw the creature around the origin (feet at y = 0, facing -Z) and return nothing.
local builders: { [string]: (model: Model, glow: Color3) -> () } = {
	ScrapFox = function(model, glow)
		fox(model, glow, {
			Fur = rgb(255, 130, 40), FurDark = rgb(222, 100, 30), Light = rgb(255, 244, 230), Dark = rgb(46, 40, 52),
			Brass = rgb(190, 150, 80), Lens = rgb(255, 190, 90), Scarf = rgb(220, 50, 50), Sack = rgb(170, 130, 80),
		})
	end,
	-- Golden Fox (hourly, Epic): the same fox in shiny gold with a royal bandana, a little crown
	-- between the ears and a trail of golden glitter.
	GoldenFox = function(model, glow)
		local gold, goldDark = rgb(255, 196, 46), rgb(214, 150, 24)
		fox(model, glow, {
			Fur = gold, FurDark = goldDark, Light = rgb(255, 240, 190), Dark = rgb(90, 56, 20),
			Brass = rgb(255, 230, 140), Lens = rgb(140, 220, 255), Scarf = rgb(120, 50, 170), Sack = rgb(150, 70, 160),
		})
		for _, child in model:GetChildren() do
			if child:IsA("BasePart") and (child.Color == gold or child.Color == goldDark) then
				child.Material = M.Metal
				child.Reflectance = 0.25
			end
		end
		-- the crown
		part(model, "Crown", C, V(0.3, 0.62, 0.62), V(0, 3.62, -1.5), gold, M.Metal, V(0, 0, 90))
		for i = 0, 4 do
			local angle = math.rad(i * 72)
			part(model, "CrownSpike", B, V(0.12, 0.26, 0.12), V(math.sin(angle) * 0.24, 3.88, -1.5 - math.cos(angle) * 0.24), gold, M.Metal, V(0, i * 72, 0))
		end
		part(model, "CrownGem", S, V(0.16, 0.16, 0.16), V(0, 3.64, -1.82), glow, M.Neon)
		local glitter = Instance.new("ParticleEmitter")
		glitter.Name = "Glitter"
		glitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		glitter.Color = ColorSequence.new(rgb(255, 220, 90))
		glitter.LightEmission = 0.6
		glitter.Size = NumberSequence.new(0.25, 0)
		glitter.Lifetime = NumberRange.new(0.6, 1.2)
		glitter.Rate = 8
		glitter.Speed = NumberRange.new(0.5, 1.5)
		glitter.SpreadAngle = Vector2.new(180, 180)
		glitter.Parent = model:FindFirstChild("Body")
	end,
}

-- Builds a creature. `glow` = the reward rarity color. Returns nil for an unknown model name.
function CreatureModels.Build(name: string, glow: Color3): Model?
	local builder = builders[name]
	if builder == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = name

	local root = part(model, "Root", B, V(3, 4, 4.5), V(0, 2, 0), glow)
	root.Transparency = 1
	builder(model, glow)

	-- Rarity presentation: ground ring + light pillar.
	local ring = part(model, "RarityRing", C, V(0.2, 6.5, 6.5), V(0, 0.12, 0), glow, M.Neon, V(0, 0, 90))
	ring.Transparency = 0.6
	local pillar = part(model, "Pillar", C, V(60, 0.8, 0.8), V(0, 34, 0), glow, M.Neon, V(0, 0, 90))
	pillar.Transparency = 0.8

	model.PrimaryPart = root
	root.PivotOffset = root.CFrame:ToObjectSpace(CFrame.new())
	return model
end

function CreatureModels.Has(name: string): boolean
	return builders[name] ~= nil
end

return CreatureModels
