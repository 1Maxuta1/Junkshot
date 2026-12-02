--!strict
--[[
	Showcase: the big item cards of the shop and the locker (picture, name, text, button) and the
	little animations on them (swinging 3D pictures, rainbow colors, a shine over featured ones).
	One Heartbeat loop for everything, 30 times a second, only for cards that still exist.

	  Showcase.Banner(list, order, spec)      a wide card (passes)
	  Showcase.Grid(list, order)              a grid for small cards
	  Showcase.Card(grid, order, spec)
]]

local RunService = game:GetService("RunService")

local ShopArt = require(script.Parent.ShopArt)
local Theme = require(script.Parent.Theme)

export type Button = { Text: string, Color: Color3, OnClick: (() -> ())? }
export type Spec = {
	Art: string, -- ShopArt key
	Title: string,
	Subtitle: string,
	Lines: { string }?,
	Button: Button,
	Badge: string?,
	Shine: boolean?,
}

local rgb = Color3.fromRGB
local Showcase = {}

local swings: { { Camera: Camera, Center: Vector3, Distance: number, Azimuth: number, Phase: number } } = {}
local rainbows: { { Frame: GuiObject, Hue: number } } = {}
local shines: { UIGradient } = {}

local function aim(entry: any, t: number)
	-- a slow, soft swing with a gentle bob (every frame, so it never steps)
	local angle = math.rad(entry.Azimuth) + math.sin(t * 0.45 + entry.Phase) * 0.42
	local direction = Vector3.new(math.sin(angle), 0.28 + math.sin(t * 0.3 + entry.Phase) * 0.05, math.cos(angle)).Unit
	entry.Camera.CFrame = CFrame.lookAt(entry.Center + direction * entry.Distance, entry.Center)
end

local animator: ShopArt.Animator = {
	Swing = function(camera: Camera, center: Vector3, distance: number, azimuth: number)
		local entry = { Camera = camera, Center = center, Distance = distance, Azimuth = azimuth, Phase = #swings * 0.7 }
		table.insert(swings, entry)
		aim(entry, os.clock())
	end,
	Rainbow = function(frame: GuiObject, hue: number)
		table.insert(rainbows, { Frame = frame, Hue = hue })
	end,
}

local started = false
local function animate()
	if started then
		return
	end
	started = true
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for index = #swings, 1, -1 do
			local entry = swings[index]
			if entry.Camera:IsDescendantOf(game) then
				aim(entry, t)
			else
				table.remove(swings, index)
			end
		end
	end)
	local wait = 0
	RunService.Heartbeat:Connect(function(dt: number)
		wait += dt
		if wait < 1 / 30 then
			return
		end
		wait = 0
		local t = os.clock()
		for index = #rainbows, 1, -1 do
			local entry = rainbows[index]
			if entry.Frame:IsDescendantOf(game) then
				local color = Color3.fromHSV((entry.Hue + t * 0.25) % 1, 0.75, 1)
				if entry.Frame:IsA("TextLabel") then
					entry.Frame.TextColor3 = color
				else
					entry.Frame.BackgroundColor3 = color
				end
			else
				table.remove(rainbows, index)
			end
		end
		for index = #shines, 1, -1 do
			local gradient = shines[index]
			if gradient:IsDescendantOf(game) then
				gradient.Offset = Vector2.new((t * 0.8 + index * 0.35) % 3.2 - 1.2, 0)
			else
				table.remove(shines, index)
			end
		end
	end)
end

local function card(parent: Instance, order: number, spec: Spec): Frame
	local top, bottom = ShopArt.Colors(spec.Art)
	local frame = Instance.new("Frame")
	frame.Name = spec.Art
	frame.LayoutOrder = order
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.BorderSizePixel = 0
	Theme.Corner(frame, UDim.new(0, 16))
	local back = Instance.new("UIGradient")
	back.Rotation = 90
	back.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.45, top:Lerp(bottom, 0.65)),
		ColorSequenceKeypoint.new(1, bottom),
	})
	back.Parent = frame
	Theme.Stroke(frame, top:Lerp(rgb(255, 255, 255), 0.35), 2.5)
	frame.Parent = parent
	return frame
end

-- The dark window with a soft glow behind the picture.
local function stage(parent: Frame, position: UDim2, size: UDim2, art: string)
	local top = ShopArt.Colors(art)
	local holder = Instance.new("Frame")
	holder.Name = "Stage"
	holder.Position = position
	holder.Size = size
	holder.BackgroundColor3 = rgb(14, 18, 40)
	holder.BackgroundTransparency = 0.35
	holder.BorderSizePixel = 0
	Theme.Corner(holder, UDim.new(0, 12))
	holder.Parent = parent
	for _, ring in { { 0.95, 0.9 }, { 0.7, 0.86 }, { 0.45, 0.82 } } do
		local halo = Instance.new("Frame")
		halo.AnchorPoint = Vector2.new(0.5, 0.5)
		halo.Position = UDim2.fromScale(0.5, 0.52)
		halo.Size = UDim2.fromScale(ring[1], ring[1])
		halo.BackgroundColor3 = top
		halo.BackgroundTransparency = ring[2]
		halo.BorderSizePixel = 0
		Theme.Corner(halo, UDim.new(1, 0))
		local ratio = Instance.new("UIAspectRatioConstraint")
		ratio.Parent = halo
		halo.Parent = holder
	end
	ShopArt.Draw(holder, art, animator)
end

local function badge(parent: Frame, text: string)
	local plate = Instance.new("Frame")
	plate.Name = "Badge"
	plate.Position = UDim2.fromOffset(-3, -3)
	plate.Size = UDim2.fromOffset(86, 22)
	plate.BackgroundColor3 = rgb(236, 48, 90)
	plate.Rotation = -6
	plate.ZIndex = 5
	Theme.Corner(plate, UDim.new(0, 8))
	Theme.Stroke(plate, rgb(255, 255, 255), 2)
	plate.Parent = parent
	local label = Theme.Label({ Name = "Text", Text = text, Size = UDim2.fromScale(0.9, 0.8), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Color = rgb(255, 255, 255), MinTextSize = 9, MaxTextSize = 14, Parent = plate })
	label.ZIndex = 6
end

local function shine(parent: Frame)
	local light = Instance.new("Frame")
	light.Name = "Shine"
	light.Size = UDim2.fromScale(1, 1)
	light.BackgroundColor3 = Color3.new(1, 1, 1)
	light.BorderSizePixel = 0
	light.Active = false
	light.Interactable = false
	light.ZIndex = 4
	Theme.Corner(light, UDim.new(0, 16))
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 18
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.43, 1),
		NumberSequenceKeypoint.new(0.5, 0.8),
		NumberSequenceKeypoint.new(0.57, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = light
	light.Parent = parent
	table.insert(shines, gradient)
end

local function button(parent: Frame, spec: Button, position: UDim2, size: UDim2, anchor: Vector2)
	local made = Instance.new("TextButton")
	made.Name = "Action"
	made.Text = ""
	made.Position = position
	made.Size = size
	made.AnchorPoint = anchor
	made.BackgroundColor3 = spec.Color
	made.AutoButtonColor = spec.OnClick ~= nil
	made.ZIndex = 6
	Theme.Corner(made, UDim.new(0, 12))
	Theme.Stroke(made, rgb(14, 20, 44), 2.5)
	made.Parent = parent
	local label = Theme.Label({ Name = "Label", Text = spec.Text, Size = UDim2.fromScale(0.92, 0.72), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Color = rgb(255, 255, 255), MinTextSize = 11, MaxTextSize = 22, Parent = made })
	label.ZIndex = 7
	Theme.TextStroke(label, rgb(14, 20, 44), 2)
	local action = spec.OnClick
	if action ~= nil then
		made.Activated:Connect(action)
	end
end

local function text(parent: Frame, name: string, value: string, position: UDim2, size: UDim2, color: Color3, max: number, left: boolean?): TextLabel
	local label = Theme.Label({ Name = name, Text = value, Size = size, Position = position, Color = color, MinTextSize = 9, MaxTextSize = max,
		XAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center, Parent = parent })
	label.ZIndex = 5
	Theme.TextStroke(label, rgb(14, 20, 44), 1.5)
	return label
end

function Showcase.Banner(list: Instance, order: number, spec: Spec)
	animate()
	local frame = card(list, order, spec)
	frame.Size = UDim2.new(1, -10, 0, 178)
	stage(frame, UDim2.fromOffset(7, 7), UDim2.new(0.36, -10, 1, -14), spec.Art)
	text(frame, "Title", spec.Title, UDim2.new(0.36, 6, 0, 8), UDim2.new(0.64, -14, 0, 28), rgb(255, 255, 255), 26, true)
	local sub = text(frame, "Subtitle", spec.Subtitle, UDim2.new(0.36, 6, 0, 37), UDim2.new(0.64, -14, 0, 30), rgb(235, 242, 255), 14, true)
	sub.TextWrapped = true
	local lines = spec.Lines or {}
	for index, line in lines do
		local column, row = (index - 1) % 2, (index - 1) // 2
		text(frame, `Line{index}`, `✔ {line}`, UDim2.new(0.36 + column * 0.32, 6, 0, 71 + row * 19), UDim2.new(0.32, -10, 0, 17), rgb(255, 240, 180), 13, true)
	end
	button(frame, spec.Button, UDim2.new(1, -9, 1, -9), UDim2.new(0.4, 0, 0, 40), Vector2.new(1, 1))
	if spec.Badge ~= nil then
		badge(frame, spec.Badge)
	end
	if spec.Shine then
		shine(frame)
	end
end

function Showcase.Grid(list: GuiObject, order: number): Frame
	local grid = Instance.new("Frame")
	grid.Name = `Grid{order}`
	grid.LayoutOrder = order
	grid.Size = UDim2.new(1, -10, 0, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.BackgroundTransparency = 1
	local layout = Instance.new("UIGridLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.CellPadding = UDim2.fromOffset(8, 8)
	local columns = if list.AbsoluteSize.X < 430 then 2 else 3
	layout.CellSize = UDim2.new(1 / columns, -8, 0, 200)
	layout.Parent = grid
	local padding = Instance.new("UIPadding") -- room for the outlines and badges
	padding.PaddingTop, padding.PaddingLeft, padding.PaddingBottom = UDim.new(0, 3), UDim.new(0, 3), UDim.new(0, 3)
	padding.Parent = grid
	grid.Parent = list
	return grid
end

function Showcase.Card(grid: Instance, order: number, spec: Spec)
	animate()
	local frame = card(grid, order, spec)
	stage(frame, UDim2.fromOffset(6, 6), UDim2.new(1, -12, 0, 96), spec.Art)
	text(frame, "Title", spec.Title, UDim2.fromOffset(6, 105), UDim2.new(1, -12, 0, 21), rgb(255, 255, 255), 18)
	local sub = text(frame, "Subtitle", spec.Subtitle, UDim2.fromOffset(8, 127), UDim2.new(1, -16, 0, 28), rgb(230, 238, 255), 12)
	sub.TextWrapped = true
	button(frame, spec.Button, UDim2.new(0.5, 0, 1, -6), UDim2.new(1, -12, 0, 36), Vector2.new(0.5, 1))
	if spec.Badge ~= nil then
		badge(frame, spec.Badge)
	end
	if spec.Shine then
		shine(frame)
	end
end

return Showcase
