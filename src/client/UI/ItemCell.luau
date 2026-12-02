--!strict
--[[
	ItemCell: an item tile in the look of the chest window (EconomyController/Bag): a 3D picture
	on a rarity-tinted card, the name on a dark plate and a price strip at the bottom.

	  ItemCell.Grid(parent, order) -> Frame   a grid holder for a Window list (between headers)
	  ItemCell.New(grid, order, itemId, price, priceColor?) -> Cell
	  cell.SetSelected(on)    green frame and a tick
	  cell.SetLocked(text?)   dims the card and shows `text` across it (nil = unlocked)
	  cell.Root.Activated     tap
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)

local Preview = require(script.Parent.Preview)
local Theme = require(script.Parent.Theme)

local ItemCell = {}

local rgb = Color3.fromRGB
local NIGHT, GOLD, GREEN = rgb(26, 33, 54), rgb(255, 205, 60), rgb(70, 200, 110)

export type Cell = {
	Root: TextButton,
	SetSelected: (on: boolean) -> (),
	SetLocked: (text: string?) -> (),
}

local function frame(parent: Instance, name: string, position: UDim2, size: UDim2, color: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Position = position
	f.Size = size
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function shade(parent: Instance, bottom: Color3)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), bottom)
	gradient.Parent = parent
end

-- `size`: true = small item tiles, a UDim2 = custom cell size (e.g. upgrade cards).
function ItemCell.Grid(parent: Instance, order: number, size: (boolean | UDim2)?): Frame
	local holder = Instance.new("Frame")
	holder.Name = `Grid{order}`
	holder.LayoutOrder = order
	holder.Size = UDim2.new(1, -8, 0, 0)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.BackgroundTransparency = 1
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.PaddingLeft = UDim.new(0, 4)
	padding.Parent = holder
	local grid = Instance.new("UIGridLayout")
	grid.CellPadding = UDim2.fromOffset(9, 9)
	grid.CellSize = if typeof(size) == "UDim2" then size elseif size == true then UDim2.fromOffset(78, 100) else UDim2.fromOffset(92, 116)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = holder
	holder.Parent = parent
	return holder
end

function ItemCell.New(grid: Instance, order: number, itemId: string, price: string, priceColor: Color3?): Cell
	local color = Rarities.GetColor(ItemConfig.GetRarity(itemId) or "Common")
	local root = Instance.new("TextButton")
	root.Name = itemId
	root.LayoutOrder = order
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundColor3 = color:Lerp(rgb(246, 250, 255), 0.72)
	root:SetAttribute("Dressed", true) -- has its own look (ButtonStyleController)
	Theme.Corner(root, UDim.new(0, 12))
	local stroke = Theme.Stroke(root, color, 2.5)
	shade(root, rgb(196, 204, 226))

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Item"
	viewport.Position = UDim2.fromScale(0.06, 0.02)
	viewport.Size = UDim2.fromScale(0.88, 0.56)
	Preview.StyleViewport(viewport)
	viewport.Parent = root
	Preview.Item(viewport, itemId)

	local plate = frame(root, "Plate", UDim2.fromScale(0, 0.58), UDim2.fromScale(1, 0.24), NIGHT)
	local name = Theme.Label({ Name = "Name", Text = ItemConfig.GetDisplayName(itemId), Size = UDim2.fromScale(0.92, 0.9), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Color = color:Lerp(rgb(255, 255, 255), 0.55), MinTextSize = 9, MaxTextSize = 13, Parent = plate })
	name.TextWrapped = true

	local strip = frame(root, "Price", UDim2.fromScale(0, 0.82), UDim2.fromScale(1, 0.18), rgb(40, 50, 80))
	Theme.Corner(strip, UDim.new(0, 10))
	local priceLabel = Theme.Label({ Name = "Text", Text = price, Size = UDim2.fromScale(0.92, 0.86), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Color = priceColor or GOLD, MinTextSize = 9, MaxTextSize = 14, Parent = strip })
	Theme.TextStroke(priceLabel, NIGHT, 1.5)

	local tick = Theme.Label({ Name = "Tick", Text = "✓", Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(4, 3),
		Color = rgb(255, 255, 255), MinTextSize = 12, MaxTextSize = 20, Parent = root })
	tick.BackgroundColor3 = GREEN
	tick.BackgroundTransparency = 0
	Theme.Corner(tick, UDim.new(1, 0))
	tick.Visible = false

	local lock = Theme.Label({ Name = "Lock", Text = "", Size = UDim2.fromScale(1, 0.58), Color = rgb(255, 255, 255), MinTextSize = 11, MaxTextSize = 18, Parent = root })
	lock.BackgroundColor3 = NIGHT
	lock.BackgroundTransparency = 0.35
	lock.ZIndex = 5
	Theme.Corner(lock, UDim.new(0, 12))
	Theme.TextStroke(lock, NIGHT, 1.5)
	lock.Visible = false

	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = root
	local function to(value: number, seconds: number)
		TweenService:Create(scale, TweenInfo.new(seconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = value }):Play()
	end
	to(1, 0.25)
	root.MouseEnter:Connect(function()
		if UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
			to(1.07, 0.12)
		end
	end)
	root.MouseLeave:Connect(function()
		to(1, 0.12)
	end)
	root.MouseButton1Down:Connect(function()
		to(0.92, 0.08)
	end)
	root.MouseButton1Up:Connect(function()
		to(1, 0.18)
	end)
	root.Parent = grid

	return {
		Root = root,
		SetSelected = function(on: boolean)
			tick.Visible = on
			if stroke ~= nil then
				stroke.Color = if on then GREEN else color
				stroke.Thickness = if on then 4 else 2.5
			end
			root.BackgroundColor3 = if on then rgb(214, 250, 222) else color:Lerp(rgb(246, 250, 255), 0.72)
		end,
		SetLocked = function(text: string?)
			lock.Visible = text ~= nil
			lock.Text = text or ""
		end,
	}
end

-- A bigger card in the same look, for upgrades and offers (the dealer's UPGRADES tab).
--   Name     title on the dark plate
--   Model    3D picture (any model) or ItemId (a catalog item)
--   Color    card / frame colour
--   Badge    small pill in the corner ("Lv 2/4", "PASS", ...)
--   Pips     { Have, Total }: one dot per level, the owned ones filled
--   Info     one short line under the name ("12 -> 14 studs")
--   Price    text of the bottom strip, PriceColor its colour
export type CardSpec = {
	Name: string,
	Model: Model?,
	ItemId: string?,
	Color: Color3,
	Badge: string?,
	Pips: { number }?,
	Info: string?,
	Price: string,
	PriceColor: Color3?,
}

function ItemCell.Card(grid: Instance, order: number, spec: CardSpec): Cell
	local color = spec.Color
	local root = Instance.new("TextButton")
	root.Name = spec.Name
	root.LayoutOrder = order
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundColor3 = color:Lerp(rgb(246, 250, 255), 0.7)
	root:SetAttribute("Dressed", true)
	Theme.Corner(root, UDim.new(0, 14))
	local stroke = Theme.Stroke(root, color, 3)
	shade(root, rgb(196, 204, 226))

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Picture"
	viewport.Position = UDim2.fromScale(0.08, 0.03)
	viewport.Size = UDim2.fromScale(0.84, 0.42)
	Preview.StyleViewport(viewport)
	viewport.Parent = root
	if spec.Model ~= nil then
		Preview.Model(viewport, spec.Model)
	elseif spec.ItemId ~= nil then
		Preview.Item(viewport, spec.ItemId)
	end

	if spec.Badge ~= nil then
		local badge = Theme.Label({ Name = "Badge", Text = spec.Badge, Size = UDim2.fromScale(0.46, 0.1), Position = UDim2.new(1, -5, 0, 5),
			AnchorPoint = Vector2.new(1, 0), Color = rgb(255, 255, 255), MinTextSize = 9, MaxTextSize = 14, Parent = root })
		badge.BackgroundColor3 = color:Lerp(NIGHT, 0.35)
		badge.BackgroundTransparency = 0
		badge.ZIndex = 3
		Theme.Corner(badge, UDim.new(1, 0))
		Theme.TextStroke(badge, NIGHT, 1)
	end

	-- level dots
	local pips = spec.Pips
	if pips ~= nil and pips[2] > 0 then
		local row = Instance.new("Frame")
		row.Name = "Pips"
		row.BackgroundTransparency = 1
		row.Position = UDim2.fromScale(0, 0.452)
		row.Size = UDim2.fromScale(1, 0.078)
		row.Parent = root
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.Padding = UDim.new(0, 6)
		layout.Parent = row
		for index = 1, pips[2] do
			local dot = Instance.new("Frame")
			dot.LayoutOrder = index
			dot.Size = UDim2.fromOffset(11, 11)
			dot.BackgroundColor3 = if index <= pips[1] then color else rgb(255, 255, 255)
			dot.BorderSizePixel = 0
			Theme.Corner(dot, UDim.new(1, 0))
			Theme.Stroke(dot, NIGHT, 1.5)
			dot.Parent = row
		end
	end

	local plate = frame(root, "Plate", UDim2.fromScale(0, 0.54), UDim2.fromScale(1, 0.16), NIGHT)
	local name = Theme.Label({ Name = "Name", Text = spec.Name, Size = UDim2.fromScale(0.92, 0.86), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Color = color:Lerp(rgb(255, 255, 255), 0.55), MinTextSize = 10, MaxTextSize = 16, Parent = plate })
	name.TextWrapped = true

	if spec.Info ~= nil then
		local info = Theme.Label({ Name = "Info", Text = spec.Info, Size = UDim2.fromScale(0.94, 0.11), Position = UDim2.fromScale(0.5, 0.765),
			AnchorPoint = Vector2.new(0.5, 0.5), Color = NIGHT, Font = Theme.FontBody, MinTextSize = 9, MaxTextSize = 14, Parent = root })
		info.TextWrapped = true
	end

	local strip = frame(root, "Price", UDim2.fromScale(0, 0.835), UDim2.fromScale(1, 0.165), rgb(40, 50, 80))
	Theme.Corner(strip, UDim.new(0, 12))
	local priceLabel = Theme.Label({ Name = "Text", Text = spec.Price, Size = UDim2.fromScale(0.92, 0.8), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Color = spec.PriceColor or GOLD, MinTextSize = 10, MaxTextSize = 17, Parent = strip })
	Theme.TextStroke(priceLabel, NIGHT, 1.5)

	local lock = Theme.Label({ Name = "Lock", Text = "", Size = UDim2.fromScale(1, 0.54), Color = rgb(255, 255, 255), MinTextSize = 12, MaxTextSize = 22, Parent = root })
	lock.BackgroundColor3 = NIGHT
	lock.BackgroundTransparency = 0.4
	lock.ZIndex = 5
	Theme.Corner(lock, UDim.new(0, 14))
	Theme.TextStroke(lock, NIGHT, 1.5)
	lock.Visible = false

	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = root
	local function to(value: number, seconds: number)
		TweenService:Create(scale, TweenInfo.new(seconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = value }):Play()
	end
	to(1, 0.25)
	root.MouseEnter:Connect(function()
		if UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
			to(1.05, 0.12)
		end
	end)
	root.MouseLeave:Connect(function()
		to(1, 0.12)
	end)
	root.MouseButton1Down:Connect(function()
		to(0.94, 0.08)
	end)
	root.MouseButton1Up:Connect(function()
		to(1, 0.18)
	end)
	root.Parent = grid

	return {
		Root = root,
		SetSelected = function(on: boolean)
			if stroke ~= nil then
				stroke.Color = if on then GREEN else color
				stroke.Thickness = if on then 4.5 else 3
			end
		end,
		SetLocked = function(text: string?)
			lock.Visible = text ~= nil
			lock.Text = text or ""
		end,
	}
end

return ItemCell
