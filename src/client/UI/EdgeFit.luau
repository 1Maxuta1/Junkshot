--!strict
--[[
	EdgeFit: moves side elements closer to the screen edges on phones with a notch or Dynamic
	Island. In landscape Roblox keeps a wide empty strip on both sides (about 62 px on iPhone
	Pro); only EDGE_MARGIN of it is kept. Screens without side insets do not change.

	  element.Parent = EdgeFit.Holder(screenGui, -1)  -- left side
	  element.Parent = EdgeFit.Holder(screenGui, 1)   -- right side

	The element keeps its own Position inside the holder.
]]

local Players = game:GetService("Players")

-- Smaller = closer to the edge; below about 40 the Dynamic Island may cover buttons.
local EDGE_MARGIN = 40

-- Extra nudge on the iPhone 17 Pro screen only (Roblox does not tell the model, so it is
-- recognised by the screen size; phones with the same size, e.g. 16 Pro and 17, get it too).
local PRO_SCREEN = Vector2.new(874, 402) -- landscape, in points
local PRO_LEFT_NUDGE = Vector2.new(-5, -5) -- left side: further left and up
local PRO_RIGHT_NUDGE = Vector2.new(-5, 0) -- right side: further left

local EdgeFit = {}

local probe: ScreenGui? = nil

-- An empty ScreenGui over the whole screen, to measure how wide the side insets are.
local function fullScreen(): ScreenGui
	if probe ~= nil then
		return probe
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "JunkshotEdgeProbe"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	probe = gui
	return gui
end

function EdgeFit.Holder(gui: ScreenGui, side: number): Frame
	local full = fullScreen()
	gui.ClipToDeviceSafeArea = false -- otherwise the moved part would be cut off

	local holder = Instance.new("Frame")
	holder.Name = if side < 0 then "LeftEdge" else "RightEdge"
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1

	local function update()
		if gui.AbsoluteSize.X <= 0 or full.AbsoluteSize.X <= 0 then
			return
		end
		local inset = if side < 0
			then gui.AbsolutePosition.X - full.AbsolutePosition.X
			else (full.AbsolutePosition.X + full.AbsoluteSize.X) - (gui.AbsolutePosition.X + gui.AbsoluteSize.X)
		local screen = full.AbsoluteSize
		local isPro = math.abs(math.max(screen.X, screen.Y) - PRO_SCREEN.X) <= 4
			and math.abs(math.min(screen.X, screen.Y) - PRO_SCREEN.Y) <= 4
		local nudge = if not isPro then Vector2.zero elseif side < 0 then PRO_LEFT_NUDGE else PRO_RIGHT_NUDGE
		holder.Position = UDim2.fromOffset(side * math.max(0, inset - EDGE_MARGIN) + nudge.X, nudge.Y)
	end
	for _, source in { gui, full } do
		source:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
		source:GetPropertyChangedSignal("AbsolutePosition"):Connect(update)
	end

	holder.Parent = gui
	update()
	return holder
end

return EdgeFit
