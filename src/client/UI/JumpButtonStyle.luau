--!strict
--[[
	JumpButtonStyle: a brighter, see-through look for Roblox's own touch jump button. Only the
	picture changes: size, position and jumping stay Roblox's.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local IDLE = 0.35 -- transparency of the blue disc
local PRESSED = 0.1

local JumpButtonStyle = {}

local function circle(parent: Instance, size: number): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(size, size)
	frame.BackgroundColor3 = Theme.Colors.White
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.Interactable = false -- touches go to Roblox's button underneath
	Theme.Corner(frame, UDim.new(1, 0))
	frame.Parent = parent
	return frame
end

local function dress(button: ImageButton)
	if button:FindFirstChild("JumpStyle") ~= nil then
		return
	end
	button.ImageTransparency = 1
	button:GetPropertyChangedSignal("ImageTransparency"):Connect(function()
		if button.ImageTransparency ~= 1 then
			button.ImageTransparency = 1
		end
	end)

	local disc = circle(button, 0.94)
	disc.Name = "JumpStyle"
	disc.BackgroundTransparency = IDLE
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.fromRGB(120, 215, 255), Color3.fromRGB(40, 120, 255))
	gradient.Parent = disc
	local stroke = Theme.Stroke(disc, Theme.Colors.White, 3)
	stroke.Transparency = 0.15

	local inner = circle(disc, 0.8)
	inner.BackgroundTransparency = 1
	local ring = Theme.Stroke(inner, Theme.Colors.White, 1.5)
	ring.Transparency = 0.6

	local arrow = Theme.Label({
		Name = "Arrow",
		Text = "▲",
		Size = UDim2.fromScale(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.47),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Color = Theme.Colors.White,
		MinTextSize = 14,
		MaxTextSize = 60,
		Parent = disc,
	})
	Theme.TextStroke(arrow, Theme.Colors.Ink, 2)

	local scale = Instance.new("UIScale")
	scale.Parent = disc
	local function press(down: boolean)
		TweenService:Create(scale, TweenInfo.new(0.08), { Scale = if down then 0.9 else 1 }):Play()
		TweenService:Create(disc, TweenInfo.new(0.08), { BackgroundTransparency = if down then PRESSED else IDLE }):Play()
	end
	button.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			press(true)
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
					press(false)
				end
			end)
		end
	end)
end

function JumpButtonStyle.Start()
	task.spawn(function()
		local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
		-- Roblox creates the touch controls late and may create them again.
		local function watch(instance: Instance)
			if instance.Name == "JumpButton" and instance:IsA("ImageButton") and instance:FindFirstAncestor("TouchGui") ~= nil then
				dress(instance)
			end
		end
		playerGui.DescendantAdded:Connect(watch)
		for _, instance in playerGui:GetDescendants() do
			watch(instance)
		end
	end)
end

return JumpButtonStyle
