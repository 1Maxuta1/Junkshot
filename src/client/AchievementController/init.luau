--!strict
--[[
	AchievementController: the full-screen reveal when an achievement is earned (the same as for
	purchases: UI/UpgradeReveal) with a medal of its tier, and the list for the ACHIEVEMENTS tab of
	the QUESTS window (AchievementController.Render). Display only; the server decides.
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AchievementConfig = require(ReplicatedStorage.Shared.Config.AchievementConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Theme = require(script.Parent.UI.Theme)
local UpgradeReveal = require(script.Parent.UI.UpgradeReveal)
local Window = require(script.Parent.EconomyController.Window)

local AchievementController = {}

local rgb = Color3.fromRGB
local localPlayer = Players.LocalPlayer
-- bronze, silver, gold, diamond
local TIERS = { rgb(214, 130, 70), rgb(200, 212, 230), rgb(255, 200, 50), rgb(120, 230, 255) }
local TIER_NAMES = { "BRONZE", "SILVER", "GOLD", "DIAMOND" }

local function part(model: Model, shape: Enum.PartType, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material)
	local p = Instance.new("Part")
	p.Shape = shape
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = model
end

-- A medal on a ribbon: rim, face, a raised star, gems for the higher tiers.
local function medal(tier: number): Model
	local model = Instance.new("Model")
	local color = TIERS[tier] or TIERS[1]
	local face = CFrame.Angles(0, math.pi / 2, 0) -- cylinder axis towards the camera
	part(model, Enum.PartType.Cylinder, Vector3.new(0.35, 3.2, 3.2), face, color:Lerp(rgb(80, 60, 40), 0.25), Enum.Material.Metal)
	part(model, Enum.PartType.Cylinder, Vector3.new(0.4, 2.6, 2.6), face, color, Enum.Material.Metal)
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		part(model, Enum.PartType.Block, Vector3.new(0.42, 1.1, 0.3), CFrame.new(math.sin(a) * 0.45, math.cos(a) * 0.45, -0.25) * CFrame.Angles(0, 0, -a),
			color:Lerp(rgb(255, 255, 255), 0.45), Enum.Material.Metal)
	end
	part(model, Enum.PartType.Cylinder, Vector3.new(0.3, 0.7, 0.7), CFrame.new(0, 0, -0.3) * face, color:Lerp(rgb(255, 255, 255), 0.6), Enum.Material.Neon)
	local ribbon = { rgb(230, 60, 80), rgb(60, 130, 255) }
	for side = -1, 1, 2 do
		part(model, Enum.PartType.Block, Vector3.new(0.9, 2.6, 0.12), CFrame.new(side * 0.55, 2.6, 0.25) * CFrame.Angles(0, 0, math.rad(side * -14)),
			ribbon[(side + 3) // 2], Enum.Material.Fabric)
	end
	if tier >= 3 then
		for i = 0, tier * 2 - 1 do
			local a = i * math.pi * 2 / (tier * 2)
			part(model, Enum.PartType.Block, Vector3.new(0.3, 0.3, 0.3), CFrame.new(math.sin(a) * 1.45, math.cos(a) * 1.45, -0.2) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
				if tier == 4 then rgb(255, 120, 220) else rgb(120, 220, 255), Enum.Material.Neon)
		end
	end
	return model
end

local function read(): any
	local raw = localPlayer:GetAttribute("Achievements")
	if type(raw) ~= "string" then
		return nil
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and type(decoded) == "table" then decoded else nil
end

-- Fills the ACHIEVEMENTS tab: earned first, then the closest to done.
function AchievementController.Render(list: Instance)
	Window.Clear(list)
	local state = read()
	if state == nil then
		Window.Header(list, 1, "Loading...")
		return
	end
	local done: { [string]: boolean } = {}
	for _, id in state.Done or {} do
		done[id] = true
	end
	local stats = state.Stats or {}
	local entries = {}
	for _, achievement in AchievementConfig.List do
		local value = math.min(stats[achievement.Event] or 0, achievement.Goal)
		table.insert(entries, { A = achievement, Done = done[achievement.Id] == true, Part = value / achievement.Goal })
	end
	table.sort(entries, function(a, b)
		if a.Done ~= b.Done then
			return a.Done
		end
		return a.Part > b.Part
	end)
	local count = 0
	for _ in done do
		count += 1
	end
	Window.Header(list, 1, `ACHIEVEMENTS  {count} / {#AchievementConfig.List}`)
	for index, entry in entries do
		local achievement = entry.A
		local value = math.min(stats[achievement.Event] or 0, achievement.Goal)
		local row = Window.Row(list, index + 1, `{if entry.Done then "🏆 " else ""}{achievement.Name}`,
			`{achievement.Description}   {TIER_NAMES[achievement.Tier]}`, nil)
		local strip = row.Frame:FindFirstChild("Rarity")
		if strip ~= nil and strip:IsA("Frame") then
			strip.BackgroundColor3 = TIERS[achievement.Tier]
		end
		local label = Window.SmallButton(row.Right, if entry.Done then "DONE" else `{value} / {achievement.Goal}`,
			if entry.Done then Theme.Colors.Success else Theme.Colors.InkSoft, UDim2.new(0, 130, 0, 40))
		label.AutoButtonColor = false
		if entry.Done then
			row.Frame.BackgroundColor3 = rgb(255, 244, 205)
		end
	end
end

AchievementController.Changed = localPlayer:GetAttributeChangedSignal("Achievements")

function AchievementController.Start()
	Remotes.GetEvent("AchievementFx").OnClientEvent:Connect(function(id: any)
		local achievement = if type(id) == "string" then AchievementConfig.Get(id) else nil
		if achievement == nil then
			return
		end
		local color = TIERS[achievement.Tier] or TIERS[1]
		UpgradeReveal.Sparks(localPlayer, color)
		UpgradeReveal.Show({
			Model = medal(achievement.Tier),
			Head = "ACHIEVEMENT!",
			Name = achievement.Name,
			Detail = `{achievement.Description}  ·  {TIER_NAMES[achievement.Tier]}`,
			Color = color,
			Seconds = 4,
		})
	end)
end

return AchievementController
