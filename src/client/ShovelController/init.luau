--!strict
--[[
	ShovelController: the DIG button for owners of the Frostbite Shovel (server: ShovelService).
	Counts down to the next dig; when ready it glows, sways and sparkles. A press shakes it and
	throws dirt and snow out of it, then asks the server to dig.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Theme = require(script.Parent.UI.Theme)
local Window = require(script.Parent.EconomyController.Window)

local ShovelController = {}

local localPlayer = Players.LocalPlayer
local rgb = Color3.fromRGB
local ICE, DEEP, DIRT = rgb(120, 210, 255), rgb(40, 90, 180), rgb(120, 84, 56)

local function owns(): boolean
	local owned = localPlayer:GetAttribute("CosmeticsOwned")
	return type(owned) == "string" and table.find(string.split(owned, ","), "toolskin_frostbite") ~= nil
end

-- A short dig in front of the character: an ice shovel stabs into the snow, levers back and
-- throws dirt, a little hole stays for a moment. Local only, nothing is sent for it.
local function digAnimation()
	local character = localPlayer.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return
	end
	local start = root.CFrame
	local ground = start.Position - Vector3.new(0, 3, 0)
	local model = Instance.new("Model")
	model.Name = "DigShovel"
	local function piece(shape: Enum.PartType, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material): { Part: Part, Offset: CFrame }
		local p = Instance.new("Part")
		p.Shape = shape
		p.Size = size
		p.Color = color
		p.Material = material
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = model
		return { Part = p, Offset = offset }
	end
	-- the shovel stands on its blade tip: +Y up the handle
	local parts = {
		piece(Enum.PartType.Cylinder, Vector3.new(3.4, 0.22, 0.22), CFrame.new(0, 2.3, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(200, 230, 255), Enum.Material.Metal),
		piece(Enum.PartType.Block, Vector3.new(0.8, 0.18, 0.2), CFrame.new(0, 4.05, 0), DEEP, Enum.Material.SmoothPlastic),
		piece(Enum.PartType.Block, Vector3.new(1.0, 1.0, 0.12), CFrame.new(0, 0.5, 0), rgb(140, 220, 255), Enum.Material.Ice),
		piece(Enum.PartType.Block, Vector3.new(0.72, 0.72, 0.1), CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(45)), rgb(170, 232, 255), Enum.Material.Ice),
		piece(Enum.PartType.Cylinder, Vector3.new(0.35, 0.32, 0.32), CFrame.new(0, 1.1, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(200, 206, 214), Enum.Material.Metal),
	}
	model.Parent = Workspace.CurrentCamera
	local spot = start * CFrame.new(0, -3, -2.6) -- in front of the feet, on the ground
	local dirt = Instance.new("Part")
	dirt.Anchored, dirt.CanCollide, dirt.CanQuery, dirt.CanTouch = true, false, false, false
	dirt.Transparency = 1
	dirt.Size = Vector3.new(1, 0.2, 1)
	dirt.CFrame = CFrame.new(spot.Position + Vector3.new(0, 0.2, 0))
	dirt.Parent = Workspace.CurrentCamera
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(DIRT, rgb(240, 245, 255))
	emitter.Size = NumberSequence.new(0.6, 0)
	emitter.Lifetime = NumberRange.new(0.5, 0.9)
	emitter.Speed = NumberRange.new(8, 14)
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.Acceleration = Vector3.new(0, -35, 0)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Enabled = false
	emitter.Parent = dirt
	local hole = Instance.new("Part")
	hole.Shape = Enum.PartType.Cylinder
	hole.Anchored, hole.CanCollide, hole.CanQuery, hole.CanTouch, hole.CastShadow = true, false, false, false, false
	hole.Size = Vector3.new(0.06, 1.6, 1.6)
	hole.Color = rgb(70, 52, 40)
	hole.Material = Enum.Material.Ground
	hole.Transparency = 1
	hole.CFrame = CFrame.new(spot.Position + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	hole.Parent = Workspace.CurrentCamera
	local began = os.clock()
	local thrown = false
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - began
		if t > 1.3 then
			connection:Disconnect()
			model:Destroy()
			TweenService:Create(hole, TweenInfo.new(2.5), { Transparency = 1 }):Play()
			task.delay(3, function()
				dirt:Destroy()
				hole:Destroy()
			end)
			return
		end
		-- raise (tilted back), stab down into the snow, lever back, lift out
		local depth, tilt
		if t < 0.3 then
			depth, tilt = 1.2 * (t / 0.3), -0.35 * (t / 0.3)
		elseif t < 0.5 then
			local a = (t - 0.3) / 0.2
			depth, tilt = 1.2 - 1.9 * a, -0.35 + 0.35 * a
		elseif t < 0.85 then
			local a = (t - 0.5) / 0.35
			depth, tilt = -0.7 + 0.3 * a, 0.6 * a
			if not thrown and a > 0.4 then
				thrown = true
				emitter:Emit(26)
				hole.Transparency = 0.15
			end
		else
			local a = (t - 0.85) / 0.45
			depth, tilt = -0.4 + 1.6 * a, 0.6 - 0.6 * a
		end
		local base = spot * CFrame.new(0, depth, 0) * CFrame.Angles(tilt, 0, 0)
		for _, entry in parts do
			entry.Part.CFrame = base * entry.Offset
		end
	end)
	local _ = ground
end

local function mount()
	local button = Window.HudButton("JunkshotShovelButton", "", ICE, UDim2.new(0, 86, 0, 38), UDim2.new(1, -120, 0, 114))
	button:SetAttribute("Dressed", true) -- its own look
	button.ClipsDescendants = false
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(150, 170, 210))
	gradient.Parent = button
	local label = button:FindFirstChild("Label") :: TextLabel
	label.Size = UDim2.new(1, -30, 0.8, 0)
	label.Position = UDim2.new(0, 28, 0.5, 0)
	label.AnchorPoint = Vector2.new(0, 0.5)
	local icon = Theme.Label({ Name = "Shovel", Text = "⛏", Size = UDim2.fromOffset(26, 26), Position = UDim2.new(0, 16, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5), Color = Color3.new(1, 1, 1), MinTextSize = 16, MaxTextSize = 24, Parent = button })
	Theme.TextStroke(icon, Theme.Colors.Ink, 1.5)
	local scale = Instance.new("UIScale")
	scale.Parent = button
	local glow = button:FindFirstChildOfClass("UIStroke")

	-- Dirt and snow flying out of the button.
	local function burst()
		for i = 1, 12 do
			local bit = Instance.new("Frame")
			bit.AnchorPoint = Vector2.new(0.5, 0.5)
			bit.Position = UDim2.new(0, 16, 0.5, 0)
			bit.Size = UDim2.fromOffset(math.random(5, 9), math.random(5, 9))
			bit.BackgroundColor3 = if i % 3 == 0 then Color3.new(1, 1, 1) else DIRT:Lerp(rgb(80, 56, 36), math.random())
			bit.BorderSizePixel = 0
			bit.ZIndex = 10
			Theme.Corner(bit, UDim.new(1, 0))
			bit.Parent = button
			local angle = math.rad(math.random(200, 340))
			local distance = math.random(30, 60)
			TweenService:Create(bit, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(0, 16 + math.cos(angle) * distance, 0.5, math.sin(angle) * distance + 20),
				BackgroundTransparency = 1,
				Rotation = math.random(-180, 180),
			}):Play()
			task.delay(0.65, bit.Destroy, bit)
		end
	end

	local digging = 0
	button.Activated:Connect(function()
		local readyAt = localPlayer:GetAttribute("ShovelReadyAt")
		if type(readyAt) ~= "number" or Workspace:GetServerTimeNow() < readyAt or os.clock() - digging < 1.5 then
			return
		end
		digging = os.clock()
		burst()
		task.spawn(digAnimation)
		task.delay(0.6, function() -- the item appears when the dirt flies
			Remotes.GetEvent("ShovelDig"):FireServer()
		end)
	end)

	local wait = 0
	RunService.Heartbeat:Connect(function(dt: number)
		wait += dt
		if wait < 1 / 30 then
			return
		end
		wait = 0
		local gui = button:FindFirstAncestorOfClass("ScreenGui")
		if gui ~= nil then
			gui.Enabled = owns()
		end
		local readyAt = localPlayer:GetAttribute("ShovelReadyAt")
		local left = if type(readyAt) == "number" then readyAt - Workspace:GetServerTimeNow() else math.huge
		local t = os.clock()
		local since = t - digging
		if since < 0.5 then -- the dig: a hard shake, then it settles
			icon.Rotation = math.sin(since * 40) * 35 * (1 - since * 2)
			scale.Scale = 1 + math.sin(since * 20) * 0.08 * (1 - since * 2)
		elseif left <= 0 then -- ready: sways, glows and asks to be pressed
			label.Text = "DIG!"
			button.BackgroundColor3 = Color3.fromHSV(0.55 + math.sin(t * 2) * 0.04, 0.55, 1)
			icon.Rotation = math.sin(t * 4) * 18
			scale.Scale = 1 + math.abs(math.sin(t * 3)) * 0.07
			if glow ~= nil then
				glow.Color = Color3.new(1, 1, 1):Lerp(rgb(255, 235, 120), (math.sin(t * 6) + 1) / 2)
				glow.Thickness = 2.5 + (math.sin(t * 6) + 1)
			end
		else
			local seconds = math.ceil(math.min(left, 15 * 60))
			label.Text = string.format("%d:%02d", seconds // 60, seconds % 60)
			button.BackgroundColor3 = DEEP
			icon.Rotation = 0
			scale.Scale = 1
			if glow ~= nil then
				glow.Color = Theme.Colors.Ink
				glow.Thickness = 2
			end
		end
	end)
end

function ShovelController.Start()
	task.spawn(mount)
end

return ShovelController
