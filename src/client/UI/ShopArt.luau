--!strict
--[[
	ShopArt: the picture of everything the shop and the locker show, by pass key, product key or
	cosmetic id. 3D pictures are built from the same models the game uses; trails and names are
	drawn with the interface. UI/Showcase animates them.

	  ShopArt.Draw(parent, key, animator)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticsConfig = require(ReplicatedStorage.Shared.Config.CosmeticsConfig)
local TrailStyles = require(ReplicatedStorage.Shared.Config.TrailStyles)
local CosmeticModels = require(ReplicatedStorage.Shared.Util.CosmeticModels)
local JunkFactory = require(ReplicatedStorage.Shared.Util.JunkFactory)

local Theme = require(script.Parent.Theme)
local UpgradeModels = require(script.Parent.UpgradeModels)

export type Animator = {
	-- A viewport camera swinging around the model.
	Swing: (camera: Camera, center: Vector3, distance: number, azimuth: number) -> (),
	-- A frame whose color runs through the rainbow.
	Rainbow: (frame: GuiObject, hue: number) -> (),
}

local rgb = Color3.fromRGB
local V = Vector3.new
local ShopArt = {}

local function part(model: Model, shape: Enum.PartType, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Shape = shape
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.Metal
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
end

local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
local GOLD, GOLD_LIGHT, GOLD_DARK = rgb(255, 196, 40), rgb(255, 232, 130), rgb(200, 134, 20)

local function coinStack(model: Model, x: number, z: number, count: number)
	for i = 0, count - 1 do
		local wobble = (i % 3 - 1) * 0.05
		part(model, Enum.PartType.Cylinder, V(0.2, 1, 1), CFrame.new(x + wobble, i * 0.22, z) * UPRIGHT, if i % 2 == 0 then GOLD else GOLD_DARK)
	end
	part(model, Enum.PartType.Cylinder, V(0.05, 0.62, 0.62), CFrame.new(x + ((count - 1) % 3 - 1) * 0.05, count * 0.22 - 0.1, z) * UPRIGHT, GOLD_LIGHT, Enum.Material.Neon)
end

-- size: 1 = a few stacks, 2 = a crate full, 3 = an open vault with gems
local function coins(size: number): Model
	local model = Instance.new("Model")
	if size == 1 then
		coinStack(model, -0.9, 0.2, 4)
		coinStack(model, 0.2, -0.3, 7)
		coinStack(model, 1.2, 0.3, 3)
	else
		local wide = if size == 3 then 4.2 else 3.4
		local body = if size == 3 then rgb(60, 70, 110) else rgb(150, 100, 60)
		local material = if size == 3 then Enum.Material.Metal else Enum.Material.WoodPlanks
		part(model, Enum.PartType.Block, V(wide, 1.4, 2.2), CFrame.new(0, 0, 0), body, material)
		for _, x in { -wide / 2 + 0.2, 0, wide / 2 - 0.2 } do
			part(model, Enum.PartType.Block, V(0.25, 1.5, 2.3), CFrame.new(x, 0, 0), GOLD_DARK)
		end
		part(model, Enum.PartType.Block, V(wide, 0.35, 2.2), CFrame.new(0, 1.7, 1.45) * CFrame.Angles(math.rad(65), 0, 0), body, material)
		local columns = if size == 3 then 5 else 4
		for i = 1, columns do
			local x = (i - (columns + 1) / 2) * 0.8
			coinStack(model, x, 0.3, 2 + (i * 3) % (if size == 3 then 5 else 3) + (if size == 3 then 3 else 1))
			coinStack(model, x + 0.35, -0.45, 2 + i % 2)
		end
		coinStack(model, wide / 2 + 0.7, -0.5, 3)
		coinStack(model, -wide / 2 - 0.7, -0.4, if size == 3 then 6 else 2)
		if size == 3 then
			for i, color in { rgb(90, 220, 255), rgb(255, 90, 190), rgb(120, 255, 150) } do
				local x = (i - 2) * 1.3
				part(model, Enum.PartType.Block, V(0.55, 0.55, 0.55), CFrame.new(x, 2.3 - math.abs(i - 2) * 0.35, -0.2) * CFrame.Angles(math.rad(45), 0.4, math.rad(35)), color, Enum.Material.Neon)
			end
		end
	end
	return model
end

local function bolt(): Model
	local model = Instance.new("Model")
	local yellow, hot = rgb(255, 220, 50), rgb(255, 250, 190)
	for _, piece in { { 0.35, 1.0, 1.7, -28 }, { 0, 0.15, 1.5, 62 }, { -0.35, -0.7, 1.7, -28 } } do
		local cf = CFrame.new(piece[1], piece[2], 0) * CFrame.Angles(0, 0, math.rad(piece[4]))
		part(model, Enum.PartType.Block, V(0.55, piece[3], 0.4), cf, yellow, Enum.Material.Neon)
		part(model, Enum.PartType.Block, V(0.2, piece[3] * 0.9, 0.46), cf, hot, Enum.Material.Neon)
	end
	part(model, Enum.PartType.Block, V(0.32, 0.32, 0.4), CFrame.new(-0.86, -1.55, 0) * CFrame.Angles(0, 0, math.rad(20)), yellow, Enum.Material.Neon)
	part(model, Enum.PartType.Cylinder, V(0.25, 3.8, 3.8), CFrame.new(0, 0, 0.6) * CFrame.Angles(0, math.pi / 2, 0), rgb(70, 40, 150))
	part(model, Enum.PartType.Cylinder, V(0.2, 3.2, 3.2), CFrame.new(0, 0, 0.5) * CFrame.Angles(0, math.pi / 2, 0), rgb(110, 70, 210))
	return model
end

-- An hourglass for the machine boosts, richer for the longer ones:
-- 1 silver with blue sand, 2 gold with orange sand and gems, 3 crystal with violet sand,
-- a crown and gems around it.
local function hourglass(tier: number): Model
	local model = Instance.new("Model")
	local frames = { rgb(205, 214, 230), rgb(255, 196, 40), rgb(150, 230, 255) }
	local sands = { rgb(80, 190, 255), rgb(255, 150, 40), rgb(190, 110, 255) }
	local frame, sand = frames[tier], sands[tier]
	local frameMaterial = if tier == 3 then Enum.Material.Glass else Enum.Material.Metal
	for _, y in { -2.05, 2.05 } do
		part(model, Enum.PartType.Cylinder, V(0.32, 2.7, 2.7), CFrame.new(0, y, 0) * UPRIGHT, frame, frameMaterial)
		part(model, Enum.PartType.Cylinder, V(0.16, 2.35, 2.35), CFrame.new(0, y * 0.9, 0) * UPRIGHT, frame:Lerp(rgb(255, 255, 255), 0.35), Enum.Material.Metal)
	end
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3
		part(model, Enum.PartType.Cylinder, V(3.8, 0.2, 0.2), CFrame.new(math.cos(a) * 1.08, 0, math.sin(a) * 1.08) * UPRIGHT, frame, frameMaterial)
	end
	-- sand: what is left on top, the falling stream, the heap below (glowing)
	part(model, Enum.PartType.Ball, V(1.05, 1.05, 1.05), CFrame.new(0, 0.62, 0), sand, Enum.Material.Neon)
	part(model, Enum.PartType.Cylinder, V(1.3, 0.09, 0.09), CFrame.new(0, -0.45, 0) * UPRIGHT, sand:Lerp(rgb(255, 255, 255), 0.4), Enum.Material.Neon)
	part(model, Enum.PartType.Ball, V(1.55, 1.55, 1.55), CFrame.new(0, -1.35, 0), sand, Enum.Material.Neon)
	-- the glass over it
	for _, y in { 0.82, -0.82 } do
		local bulb = Instance.new("Part")
		bulb.Shape = Enum.PartType.Ball
		bulb.Size = V(1.9, 1.9, 1.9)
		bulb.CFrame = CFrame.new(0, y, 0)
		bulb.Color = rgb(225, 245, 255)
		bulb.Material = Enum.Material.Glass
		bulb.Transparency = 0.55
		bulb.Anchored = true
		bulb.Parent = model
	end
	part(model, Enum.PartType.Cylinder, V(0.5, 0.42, 0.42), CFrame.new(0, 0, 0) * UPRIGHT, rgb(225, 245, 255), Enum.Material.Glass)
	if tier >= 2 then
		for i = 0, 5 do
			local a = i * math.pi / 3
			for _, y in { -2.05, 2.05 } do
				part(model, Enum.PartType.Block, V(0.24, 0.24, 0.24), CFrame.new(math.cos(a) * 1.36, y, math.sin(a) * 1.36) * CFrame.Angles(math.rad(45), a, math.rad(45)),
					if tier == 3 then rgb(255, 110, 220) else rgb(230, 50, 70), Enum.Material.Neon)
			end
		end
	end
	if tier == 3 then
		part(model, Enum.PartType.Cylinder, V(0.3, 1.5, 1.5), CFrame.new(0, 2.38, 0) * UPRIGHT, rgb(255, 205, 50), Enum.Material.Metal)
		for i = 0, 4 do
			local a = i * math.pi * 2 / 5
			part(model, Enum.PartType.Block, V(0.24, 0.6, 0.24), CFrame.new(math.cos(a) * 0.62, 2.78, math.sin(a) * 0.62), rgb(255, 205, 50), Enum.Material.Metal)
			part(model, Enum.PartType.Ball, V(0.2, 0.2, 0.2), CFrame.new(math.cos(a) * 0.62, 3.12, math.sin(a) * 0.62), rgb(120, 230, 255), Enum.Material.Neon)
		end
		for i = 0, 7 do
			local a = i * math.pi / 4
			part(model, Enum.PartType.Block, V(0.22, 0.22, 0.22), CFrame.new(math.cos(a) * 2.0, math.sin(i * 1.7) * 1.2, math.sin(a) * 2.0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
				if i % 2 == 0 then rgb(255, 230, 120) else rgb(150, 230, 255), Enum.Material.Neon)
		end
	end
	return model
end

local function viewport(parent: GuiObject, model: Model, azimuth: number, animator: Animator)
	local frame = Instance.new("ViewportFrame")
	frame.Name = "Art"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Ambient = rgb(200, 205, 225)
	frame.LightColor = rgb(255, 248, 235)
	frame.LightDirection = Vector3.new(-1, -2, 1)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
		end
	end
	model.Parent = frame
	local box, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 32
	camera.Parent = frame
	frame.CurrentCamera = camera
	animator.Swing(camera, box.Position, size.Magnitude * 1.5, azimuth)
	frame.Parent = parent
end

-- A waving trail drawn with frames, in the colors of the real one.
local function trail(parent: GuiObject, style: TrailStyles.Style, animator: Animator)
	local canvas = Instance.new("Frame")
	canvas.Name = "Art"
	canvas.Size = UDim2.fromScale(1, 1)
	canvas.BackgroundTransparency = 1
	canvas.ClipsDescendants = true
	canvas.Parent = parent
	local SEGMENTS = 14
	for _, band in style.Bands do
		local middle = (band.High + band.Low) / 2
		local width = math.clamp((band.High - band.Low) / 3.4, 0.03, 0.16)
		for i = 0, SEGMENTS - 1 do
			local a = i / (SEGMENTS - 1)
			local x = 0.08 + a * 0.74
			local wave = math.sin(a * 6 + 0.6) * 0.13 * (1 - a * 0.7)
			local slope = math.cos(a * 6 + 0.6) * (1 - a * 0.7)
			local segment = Instance.new("Frame")
			segment.AnchorPoint = Vector2.new(0.5, 0.5)
			segment.Position = UDim2.fromScale(x, 0.5 - middle * 0.24 * (0.35 + a * 0.65) + wave)
			segment.Size = UDim2.fromScale(0.74 / SEGMENTS * 1.7, width * (0.25 + a * 0.75))
			segment.Rotation = slope * 28
			segment.BorderSizePixel = 0
			segment.BackgroundColor3 = band.Colors[1]:Lerp(band.Colors[#band.Colors], 1 - a)
			segment.BackgroundTransparency = math.clamp(band.Fade + (1 - a) * 0.75, 0, 0.95)
			Theme.Corner(segment, UDim.new(1, 0))
			segment.Parent = canvas
			if band.Rainbow then
				animator.Rainbow(segment, (band.Hue or 0) + a * 0.18)
			end
		end
	end
	local seed = 0
	for _, particles in style.Particles do
		for i = 1, math.min(particles.Rate, 9) do
			seed += 1
			local dot = Theme.Label({
				Name = "Spark",
				Text = if particles.Texture == "smoke" then "●" else "✦",
				Size = UDim2.fromScale(0.09, 0.14),
				Position = UDim2.fromScale((seed * 0.618) % 0.82 + 0.06, (seed * 0.373) % 0.72 + 0.1),
				Color = particles.Colors[(i % #particles.Colors) + 1],
				MinTextSize = 6,
				MaxTextSize = 8 + math.floor(particles.Size * 14),
				Parent = canvas,
			})
			dot.TextTransparency = if particles.Texture == "smoke" then 0.65 else 0.1
		end
	end
	local orb = Instance.new("Frame")
	orb.AnchorPoint = Vector2.new(0.5, 0.5)
	orb.Position = UDim2.fromScale(0.87, 0.5)
	orb.Size = UDim2.fromScale(0.16, 0.34)
	orb.BackgroundColor3 = Color3.new(1, 1, 1)
	Theme.Corner(orb, UDim.new(1, 0))
	Theme.Stroke(orb, style.Bands[1].Colors[1], 3)
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = orb
	orb.Parent = canvas
end

local function words(parent: GuiObject, text: string, color: Color3, rainbow: boolean, animator: Animator)
	local label = Theme.Label({
		Name = "Art",
		Text = `✦ {text} ✦`,
		Size = UDim2.fromScale(0.94, 0.4),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Color = color,
		MinTextSize = 10,
		MaxTextSize = 30,
		Parent = parent,
	})
	Theme.TextStroke(label, rgb(16, 18, 40), 2.5)
	if rainbow then
		animator.Rainbow(label, 0)
	end
end

-- Several models side by side.
local function together(...: { any }): Model
	local scene = Instance.new("Model")
	for _, entry in { ... } do
		local model = CosmeticModels.Build(entry[1], true)
		if model ~= nil then
			model:PivotTo(entry[2])
			model.Parent = scene
		end
	end
	return scene
end

local MODELS: { [string]: { any } } = { -- cosmetic id -> builder name, camera azimuth
	backpack_frosty = { "FrostyBackpack", 20 },
	toolskin_frostbite = { "FrostbiteShovel", 0 },
	companion_snowbot = { "Snowbot", 180 },
	companion_aurora_fox = { "AuroraFox", 150 },
}

-- A glowing orb with the trail's ribbons wrapped around it (the reveal's picture of a trail).
local function trailModel(style: TrailStyles.Style): Model
	local model = Instance.new("Model")
	part(model, Enum.PartType.Ball, V(1.6, 1.6, 1.6), CFrame.new(), Color3.new(1, 1, 1), Enum.Material.Neon)
	for index, band in style.Bands do
		local count = 14
		for i = 0, count - 1 do
			local a = i / count * math.pi * 2
			local color = band.Colors[1]:Lerp(band.Colors[#band.Colors], i / count)
			local tilt = CFrame.Angles(0, 0, math.rad(index * 32 - 40))
			part(model, Enum.PartType.Block, V(0.55, 0.16, 0.12), tilt * CFrame.Angles(0, a, 0) * CFrame.new(1.4 + index * 0.18, 0, 0) * CFrame.Angles(0, math.pi / 2, 0),
				color, Enum.Material.Neon)
		end
	end
	return model
end

-- The 3D model shown in the purchase reveal (UI/UpgradeReveal), or nil.
function ShopArt.Model(key: string): Model?
	local trails = { TrailFrost = "aura_frost", TrailFlame = "aura_flame", TrailGalaxy = "aura_galaxy", TrailRainbow = "aura_rainbow" }
	if key == "StarterPack" then
		return together({ "Snowbot", CFrame.new(-1.3, 0, 0) }, { "FrostyBackpack", CFrame.new(1.7, 1.6, 0) * CFrame.Angles(0, math.pi, 0) })
	elseif key == "AuroraPass" then
		return together({ "AuroraFox", CFrame.new() })
	elseif key == "FastMachine" then
		return UpgradeModels.Build("Speed", 5)
	elseif key == "Klunks5k" or key == "Klunks25k" or key == "Klunks100k" then
		return coins(if key == "Klunks5k" then 1 elseif key == "Klunks25k" then 2 else 3)
	elseif string.sub(key, 1, 10) == "SpeedBoost" then
		return hourglass(if key == "SpeedBoost12h" then 3 elseif key == "SpeedBoost3h" then 2 else 1)
	elseif string.sub(key, 1, 4) == "Skip" then
		return bolt()
	elseif string.sub(key, 1, 9) == "WalkBoost" then
		return JunkFactory.Build("rocket_boots", "World")
	elseif (trails :: any)[key] ~= nil then
		return trailModel(TrailStyles[(trails :: any)[key]])
	end
	return nil
end

function ShopArt.Draw(parent: GuiObject, key: string, animator: Animator)
	if key == "StarterPack" then
		viewport(parent, together(
			{ "Snowbot", CFrame.new(-1.3, 0, 0) },
			{ "FrostyBackpack", CFrame.new(1.7, 1.6, 0) * CFrame.Angles(0, math.pi, 0) }
		), 180, animator)
	elseif key == "AuroraPass" then
		viewport(parent, together({ "AuroraFox", CFrame.new() }), 148, animator)
	elseif key == "FastMachine" then
		local model = UpgradeModels.Build("Speed", 5)
		if model ~= nil then
			viewport(parent, model, 150, animator)
		end
	elseif key == "Klunks5k" or key == "Klunks25k" or key == "Klunks100k" then
		viewport(parent, coins(if key == "Klunks5k" then 1 elseif key == "Klunks25k" then 2 else 3), 165, animator)
	elseif string.sub(key, 1, 10) == "SpeedBoost" then
		viewport(parent, hourglass(if key == "SpeedBoost12h" then 3 elseif key == "SpeedBoost3h" then 2 else 1), 160, animator)
	elseif string.sub(key, 1, 9) == "WalkBoost" then
		local boots = JunkFactory.Build("rocket_boots", "World")
		if boots ~= nil then
			viewport(parent, boots, 200, animator)
		end
	elseif key == "TrailFrost" or key == "TrailFlame" or key == "TrailGalaxy" or key == "TrailRainbow" then
		local ids = { TrailFrost = "aura_frost", TrailFlame = "aura_flame", TrailGalaxy = "aura_galaxy", TrailRainbow = "aura_rainbow" }
		trail(parent, TrailStyles[(ids :: any)[key]], animator)
	elseif TrailStyles[key] ~= nil then
		trail(parent, TrailStyles[key], animator)
	elseif MODELS[key] ~= nil then
		viewport(parent, together({ MODELS[key][1], CFrame.new() }), MODELS[key][2], animator)
	elseif key == "machine_aurora" then
		local model = UpgradeModels.Build("Level", 3)
		if model ~= nil then
			local tints = { rgb(30, 44, 90), rgb(90, 255, 200), rgb(150, 110, 255) }
			local index = 0
			for _, descendant in model:GetDescendants() do
				if descendant:IsA("BasePart") then
					index += 1
					descendant.Color = tints[index % #tints + 1]
				end
			end
			viewport(parent, model, 150, animator)
		end
	else
		local cosmetic = CosmeticsConfig.Get(key)
		if cosmetic ~= nil then
			words(parent, if cosmetic.Category == "Nickname" then game:GetService("Players").LocalPlayer.DisplayName else cosmetic.DisplayName,
				cosmetic.TitleColor or Color3.new(1, 1, 1), cosmetic.Category == "Nickname", animator)
		end
	end
end

-- The two colors of an item's card (top, bottom).
function ShopArt.Colors(key: string): (Color3, Color3)
	local themes: { [string]: { Color3 } } = {
		StarterPack = { rgb(255, 160, 50), rgb(120, 46, 20) },
		AuroraPass = { rgb(70, 230, 190), rgb(60, 30, 130) },
		FastMachine = { rgb(70, 180, 255), rgb(24, 40, 120) },
		TrailFrost = { rgb(110, 200, 255), rgb(20, 50, 110) },
		TrailFlame = { rgb(255, 130, 50), rgb(100, 16, 16) },
		TrailGalaxy = { rgb(170, 90, 255), rgb(24, 10, 66) },
		TrailRainbow = { rgb(255, 205, 70), rgb(110, 30, 130) },
		Klunks5k = { rgb(255, 205, 80), rgb(130, 74, 14) },
		Klunks25k = { rgb(255, 170, 50), rgb(120, 52, 10) },
		Klunks100k = { rgb(255, 120, 190), rgb(90, 20, 110) },
		SpeedBoost = { rgb(180, 120, 255), rgb(46, 20, 110) },
		SpeedBoost3h = { rgb(255, 200, 60), rgb(130, 40, 120) },
		SpeedBoost12h = { rgb(255, 90, 200), rgb(30, 10, 90) },
		WalkBoost30m = { rgb(110, 230, 150), rgb(16, 80, 60) },
		WalkBoost3h = { rgb(80, 220, 255), rgb(20, 60, 120) },
		WalkBoost12h = { rgb(255, 220, 90), rgb(20, 110, 80) },
	}
	local byCosmetic: { [string]: string } = {
		aura_frost = "TrailFrost", aura_flame = "TrailFlame", aura_galaxy = "TrailGalaxy", aura_rainbow = "TrailRainbow",
		backpack_frosty = "StarterPack", toolskin_frostbite = "StarterPack", companion_snowbot = "StarterPack", title_early_scrapper = "StarterPack",
	}
	local theme = themes[key] or themes[byCosmetic[key] or "AuroraPass"]
	return theme[1], theme[2]
end

return ShopArt
