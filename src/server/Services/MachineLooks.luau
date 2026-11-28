--!strict
--[[
	MachineLooks: what the upgrades of a personal machine look like. MachineService calls Apply
	whenever it publishes the machine; the parts are rebuilt only when an upgrade level changed.

	  Machine Level 2, 3     new paint, corner trims, antenna with a dish, second chimney, base
	                         lights, stars on the sign; level 3 adds a crystal core and neon edges
	  Processing Speed 2..6  one glowing cooling pipe per level on the left side; from level 4
	                         two thrusters on the back
	  Output Storage 2, 3    crates for the finished goods on the right

	Positions are local to the middle of the base's underside; -Z is the front (see
	tools/map/Prefabs.RecyclingMachine). Nothing collides, so nobody gets stuck.
]]

local MachineLooks = {}

local FOLDER = "UpgradeParts"
local rgb = Color3.fromRGB
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- stands a cylinder (axis X) up
local ALONG_Z = CFrame.Angles(0, math.pi / 2, 0)

local STEEL, DARK, GOLD = rgb(196, 206, 220), rgb(38, 46, 66), rgb(255, 205, 50)
local CYAN, MINT, VIOLET = rgb(80, 225, 255), rgb(110, 255, 190), rgb(190, 120, 255)

-- Body and stripe colors per Machine Level (level 1 = the template's own orange and yellow).
local PAINT = {
	{ Body = rgb(255, 148, 36), Stripe = rgb(255, 204, 48) },
	{ Body = rgb(36, 170, 180), Stripe = rgb(226, 236, 248) },
	{ Body = rgb(120, 80, 200), Stripe = rgb(255, 205, 50) },
}

-- skin: the owner's equipped "Machine" cosmetic (nil = none).
function MachineLooks.Apply(model: Model, upgrades: { Speed: number, Storage: number, Level: number }, skin: string?)
	local signature = `{upgrades.Level}-{upgrades.Speed}-{upgrades.Storage}-{skin or ""}`
	if model:GetAttribute("Looks") == signature then
		return
	end
	local base = model:FindFirstChild("Base")
	if base == nil or not base:IsA("BasePart") then
		return
	end
	model:SetAttribute("Looks", signature)
	local old = model:FindFirstChild(FOLDER)
	if old ~= nil then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	local origin = base.CFrame * CFrame.new(0, -base.Size.Y / 2, 0)

	local function add(size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
		local part = Instance.new("Part")
		part.Name = "UpgradePart" -- never a name MachineController looks for
		part.Shape = shape or Enum.PartType.Block
		part.Size = size
		part.CFrame = origin * offset
		part.Color = color
		part.Material = material or Enum.Material.SmoothPlastic
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = math.max(size.X, size.Y, size.Z) >= 2.5
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = folder
		return part
	end
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(x, y, z)
	end
	local neon, metal, cylinder, ball = Enum.Material.Neon, Enum.Material.Metal, Enum.PartType.Cylinder, Enum.PartType.Ball

	local level = math.clamp(upgrades.Level, 1, #PAINT)
	for name, color in { Body = PAINT[level].Body, BodyStripe = PAINT[level].Stripe } do
		local part = model:FindFirstChild(name)
		if part ~= nil and part:IsA("BasePart") then
			part.Color = color
		end
	end

	if level >= 2 then
		local trim = if level >= 3 then GOLD else STEEL
		for _, x in { -7.1, 7.1 } do
			for _, z in { -4.6, 6.6 } do
				add(Vector3.new(0.7, 11, 0.7), at(x, 6.7, z), trim, metal)
				add(Vector3.new(1, 1, 1), at(x, 12.2, z), trim, metal, ball)
			end
		end
		-- second chimney
		add(Vector3.new(4, 1.6, 1.6), at(1.2, 15.2, 5) * UPRIGHT, STEEL, metal, cylinder)
		add(Vector3.new(0.5, 2, 2), at(1.2, 17.2, 5) * UPRIGHT, trim, metal, cylinder)
		-- antenna with a dish
		add(Vector3.new(6, 0.3, 0.3), at(-6.4, 16.2, 5.6) * UPRIGHT, DARK, metal, cylinder)
		add(Vector3.new(0.3, 2.8, 2.8), at(-6.4, 17.6, 5.2) * ALONG_Z * CFrame.Angles(0, 0, math.rad(25)), STEEL, metal, cylinder)
		add(Vector3.new(0.7, 0.7, 0.7), at(-6.4, 19.4, 5.6), CYAN, neon, ball)
		-- lights along the front of the base
		for i = -4, 4 do
			add(Vector3.new(1.2, 0.35, 0.2), at(i * 2.3, 0.7, -8.1), if level >= 3 then VIOLET else CYAN, neon)
		end
		-- one star on the sign for every level above the first
		for i = 1, level - 1 do
			local x = (i - (level) / 2) * 2.2
			add(Vector3.new(1.1, 1.1, 0.4), at(x, 23.4, -1.5) * CFrame.Angles(0, 0, math.pi / 4), GOLD, neon)
			add(Vector3.new(1.1, 1.1, 0.35), at(x, 23.4, -1.5), GOLD, neon)
		end
	end

	if level >= 3 then
		-- crystal core in a golden cradle
		add(Vector3.new(0.8, 3.4, 3.4), at(1.6, 14.3, 1.6) * UPRIGHT, GOLD, metal, cylinder)
		for i = 0, 2 do
			add(Vector3.new(1.5, 3.6, 0.87), at(1.6, 17.2, 1.6) * CFrame.Angles(0, i * math.pi / 3, 0), VIOLET, neon)
		end
		add(Vector3.new(1, 1, 1), at(1.6, 19.2, 1.6) * CFrame.Angles(math.rad(45), 0, math.rad(35)), VIOLET, neon)
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3
			add(Vector3.new(0.35, 3, 0.35), at(1.6 + math.cos(a) * 1.5, 16, 1.6 + math.sin(a) * 1.5), GOLD, metal)
		end
		local glow = Instance.new("PointLight")
		glow.Color = VIOLET
		glow.Range = 16
		glow.Brightness = 1.2
		glow.Shadows = false
		glow.Parent = add(Vector3.new(0.6, 0.6, 0.6), at(1.6, 17.2, 1.6), VIOLET, neon, ball)
		-- neon edges of the roof
		for _, z in { -5.05, 7.05 } do
			add(Vector3.new(15.1, 0.25, 0.2), at(0, 12.7, z), VIOLET, neon)
		end
		for _, x in { -7.55, 7.55 } do
			add(Vector3.new(0.2, 0.25, 12.1), at(x, 12.7, 1), VIOLET, neon)
		end
	end

	for i = 1, math.clamp(upgrades.Speed - 1, 0, 5) do
		local y = 2.4 + i * 1.7
		add(Vector3.new(8.5, 0.8, 0.8), at(-7.55, y, 1) * ALONG_Z, STEEL, metal, cylinder)
		for _, z in { -1.6, 1, 3.6 } do
			add(Vector3.new(0.45, 1, 1), at(-7.55, y, z) * ALONG_Z, MINT, neon, cylinder)
		end
		for _, z in { -3.4, 5.4 } do
			add(Vector3.new(0.7, 1.2, 0.5), at(-7.35, y, z), DARK, metal)
		end
	end
	if upgrades.Speed >= 4 then
		for _, x in { -3.2, 3.2 } do
			add(Vector3.new(1.6, 2.8, 2.8), at(x, 5, 7.2) * ALONG_Z, DARK, metal, cylinder)
			add(Vector3.new(0.4, 3.2, 3.2), at(x, 5, 7.9) * ALONG_Z, STEEL, metal, cylinder)
			add(Vector3.new(0.2, 2.1, 2.1), at(x, 5, 8.2) * ALONG_Z, if upgrades.Speed >= 6 then CYAN else rgb(255, 150, 60), neon, cylinder)
		end
	end

	local function crate(x: number, y: number, z: number, size: number)
		add(Vector3.new(size, size, size), at(x, y, z), rgb(176, 124, 74), Enum.Material.WoodPlanks)
		add(Vector3.new(size + 0.15, 0.3, size + 0.15), at(x, y + size * 0.32, z), DARK, metal)
		add(Vector3.new(size * 0.45, size * 0.45, 0.1), at(x, y - 0.1, z - size / 2 - 0.05), GOLD, neon)
	end
	if upgrades.Storage >= 2 then
		crate(9.3, 2.45, -5.8, 2.5)
		crate(9.3, 4.7, -5.7, 2)
	end
	if upgrades.Storage >= 3 then
		crate(9.4, 2.3, -3, 2.2)
		crate(-9.2, 2.45, -5.8, 2.5)
		crate(-9.2, 4.7, -5.7, 2)
	end

	local stripe = model:FindFirstChild("BodyStripe")
	if stripe ~= nil and stripe:IsA("BasePart") then
		stripe.Material = if skin == "machine_aurora" then neon else Enum.Material.SmoothPlastic
	end
	if skin == "machine_aurora" then
		local colors = { MINT, CYAN, VIOLET }
		for name, color in { Body = rgb(24, 34, 72), BodyStripe = MINT } do
			local part = model:FindFirstChild(name)
			if part ~= nil and part:IsA("BasePart") then
				part.Color = color
			end
		end
		-- three waving ribbons of light above the roof
		for ribbon, color in colors do
			for i = 0, 15 do
				local x = -8.5 + i * 1.13
				local wave = math.sin(i * 0.55 + ribbon * 1.7)
				local band = add(Vector3.new(1.2, 1.5 + math.abs(wave) * 1.6, 0.12),
					at(x, 24.6 + ribbon * 0.8 + wave * 1.1, 1 + ribbon * 1.6) * CFrame.Angles(0, 0, math.cos(i * 0.55 + ribbon * 1.7) * 0.35), color, neon)
				band.Transparency = 0.45 + math.abs(i - 7.5) / 22
				band.CastShadow = false
			end
		end
		-- stars on the front and sides of the body
		for i, spot in { { -5.8, 11.4 }, { 0.2, 11.6 }, { 6, 10.9 }, { -0.4, 4 }, { 0.5, 7.8 }, { 6.3, 3.4 }, { -6.4, 2.9 } } do
			add(Vector3.new(0.35, 0.35, 0.1), at(spot[1], spot[2], -4.58) * CFrame.Angles(0, 0, math.pi / 4), colors[i % 3 + 1], neon)
		end
		local source = add(Vector3.new(12, 0.2, 8), at(0, 22.5, 2), MINT)
		source.Transparency = 1
		local sparks = Instance.new("ParticleEmitter")
		sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparks.Color = ColorSequence.new(MINT, VIOLET)
		sparks.Rate = 14
		sparks.Lifetime = NumberRange.new(2, 3.5)
		sparks.Speed = NumberRange.new(0.5, 1.5)
		sparks.EmissionDirection = Enum.NormalId.Bottom
		sparks.Size = NumberSequence.new(0.7, 0)
		sparks.LightEmission = 1
		sparks.Parent = source
		local light = Instance.new("PointLight")
		light.Color = MINT
		light.Range = 20
		light.Shadows = false
		light.Parent = source
	end

	folder.Parent = model
end

return MachineLooks
