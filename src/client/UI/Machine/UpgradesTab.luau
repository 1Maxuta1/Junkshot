--!strict
--[[
	UpgradesTab: Klunks upgrades (MachineConfig.Upgrades) and the optional Robux section
	(MonetizationConfig). Products with id 0 are shown as "Coming soon" and cannot be bought.
	Prices and levels shown here are informational; the server checks and charges.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MachineConfig = require(ReplicatedStorage.Shared.Config.MachineConfig)
local MonetizationConfig = require(ReplicatedStorage.Shared.Config.MonetizationConfig)
local KlunksFormat = require(ReplicatedStorage.Shared.Util.KlunksFormat)
local Preview = require(script.Parent.Parent.Preview)
local UpgradeModels = require(script.Parent.Parent.UpgradeModels)
local Theme = require(script.Parent.Parent.Theme)
local ShopController = require(script.Parent.Parent.Parent.ShopController)
local Widgets = require(script.Parent.Widgets)

local UpgradesTab = {}

local function describe(upgradeId: string, value: number): string
	if upgradeId == "Speed" then
		return `{math.floor((1 - value) * 100 + 0.5)}% faster`
	elseif upgradeId == "Storage" then
		return `{value} tray slot{if value == 1 then "" else "s"}`
	end
	return `Level {value}`
end

type Row = { Info: TextLabel, Button: TextButton, Label: TextLabel }

function UpgradesTab.Mount(container: Frame, actions: Widgets.Actions): Widgets.Tab
	local scroller = Instance.new("ScrollingFrame")
	scroller.Name = "List"
	scroller.Size = UDim2.fromScale(1, 1)
	scroller.BackgroundTransparency = 1
	scroller.BorderSizePixel = 0
	scroller.ScrollBarThickness = 6
	scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroller.CanvasSize = UDim2.new()
	scroller.Parent = container
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroller

	local function row(order: number, title: string, buttonColor: Color3?): Row
		local frame = Instance.new("Frame")
		frame.Name = title
		frame.LayoutOrder = order
		frame.Size = UDim2.new(1, -10, 0, 52)
		frame.BackgroundColor3 = Theme.Colors.PanelTint
		Theme.Corner(frame, UDim.new(0, 10))
		frame.Parent = scroller
		local info = Theme.Label({
			Name = "Info",
			Text = title,
			Size = UDim2.new(0.68, -10, 1, -8),
			Position = UDim2.fromOffset(10, 4),
			Color = Theme.Colors.Ink,
			Font = Theme.FontBody,
			MinTextSize = 10,
			MaxTextSize = 16,
			XAlignment = Enum.TextXAlignment.Left,
			Parent = frame,
		})
		info.RichText = true
		local button, label = Widgets.Button({
			Name = "Buy",
			Text = "BUY",
			Size = UDim2.new(0.3, -6, 1, -8),
			Position = UDim2.new(1, -4, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			Color = buttonColor,
			Parent = frame,
		})
		return { Info = info, Button = button, Label = label }
	end

	local upgradeRows: { [string]: Row } = {}
	local icons: { [string]: { Viewport: ViewportFrame, Level: number } } = {}
	for index, upgradeId in MachineConfig.UpgradeOrder do
		local definition = (MachineConfig.Upgrades :: any)[upgradeId]
		local entry = row(20 + index, definition.DisplayName) -- below the Robux rows
		entry.Button.Activated:Connect(function()
			actions.Upgrade(upgradeId)
		end)
		local disc = Instance.new("Frame")
		disc.Name = "Icon"
		disc.AnchorPoint = Vector2.new(0, 0.5)
		disc.Position = UDim2.new(0, 6, 0.5, 0)
		disc.Size = UDim2.fromOffset(44, 44)
		disc.BackgroundColor3 = Theme.Colors.InkSoft
		Theme.Corner(disc, UDim.new(0, 10))
		Theme.Stroke(disc, Theme.Colors.Accent, 2)
		local viewport = Instance.new("ViewportFrame")
		viewport.Size = UDim2.fromScale(1, 1)
		Preview.StyleViewport(viewport)
		viewport.Parent = disc
		disc.Parent = entry.Info.Parent
		entry.Info.Position += UDim2.fromOffset(50, 0)
		entry.Info.Size -= UDim2.fromOffset(50, 0)
		icons[upgradeId] = { Viewport = viewport, Level = 0 }
		upgradeRows[upgradeId] = entry
	end

	local robuxHeader = Theme.Label({
		Name = "RobuxHeader",
		Text = "Robux boosts (optional)",
		Size = UDim2.new(1, -10, 0, 26),
		Color = Theme.Colors.InkSoft,
		MinTextSize = 12,
		MaxTextSize = 18,
		XAlignment = Enum.TextXAlignment.Left,
		Parent = scroller,
	})
	robuxHeader.LayoutOrder = 0 -- Robux offers are always first

	-- passes first (1..), then products (10..)
	local offers: { { Frame: GuiObject, Entry: any, Row: Row, Key: string? } } = {} -- the Robux rows
	local order = 10
	for key, product in MonetizationConfig.Products do
		if not product.ShowInMachine then
			continue
		end
		local entry = row(order, product.DisplayName, Theme.Colors.Success)
		table.insert(offers, { Frame = entry.Info.Parent :: GuiObject, Entry = product, Row = entry, Key = nil })
		order += 1
		local available = product.ProductId ~= 0
		entry.Info.Text = `<b>{product.DisplayName}</b>\n{product.Description}`
		entry.Label.Text = if available then "R$" else "SOON"
		entry.Button.BackgroundColor3 = if available then Theme.Colors.Success else Theme.Colors.InkSoft
		entry.Button.Activated:Connect(function()
			if available then
				actions.BuyProduct(key)
			end
		end)
	end
	order = 1
	for key, pass in MonetizationConfig.GamePasses do
		if not pass.ShowInMachine then
			continue
		end
		local entry = row(order, pass.DisplayName, Theme.Colors.Success)
		table.insert(offers, { Frame = entry.Info.Parent :: GuiObject, Entry = pass, Row = entry, Key = key })
		order += 1
		local available = pass.GamePassId ~= 0
		entry.Info.Text = `<b>{pass.DisplayName}</b>\n{pass.Description}`
		entry.Label.Text = if available then "PASS" else "SOON"
		entry.Button.BackgroundColor3 = if available then Theme.Colors.Success else Theme.Colors.InkSoft
		entry.Button.Activated:Connect(function()
			if available then
				actions.BuyPass(key)
			end
		end)
	end

	local function render(view: Widgets.View)
		for _, offer in offers do
			local player = game:GetService("Players").LocalPlayer
			offer.Frame.Visible = MonetizationConfig.AllowedFor(player, offer.Entry)
			local isPass = offer.Key ~= nil
			local id = if isPass then offer.Entry.GamePassId else offer.Entry.ProductId
			local owned = isPass and player:GetAttribute(`Pass_{offer.Key}`) == true
			-- the price on the button (the live one once Roblox has answered)
			offer.Row.Label.Text = if owned then "OWNED"
				elseif id == 0 then "SOON"
				else ShopController.PriceText(if isPass then "pass" else "product", id, offer.Entry.PriceRobux)
			offer.Row.Button.BackgroundColor3 = if owned or id == 0 then Theme.Colors.InkSoft else Theme.Colors.Success
		end
		for upgradeId, entry in upgradeRows do
			local definition = (MachineConfig.Upgrades :: any)[upgradeId]
			local level = (view.Upgrades :: any)[upgradeId] :: number
			local current = definition.Levels[level].Value
			local nextLevel = definition.Levels[level + 1]
			local icon, shown = icons[upgradeId], math.min(level + 1, #definition.Levels)
			if icon.Level ~= shown then -- the next level's picture; drawn only when it changes
				icon.Level = shown
				Preview.Model(icon.Viewport, UpgradeModels.Build(upgradeId, shown))
			end
			if nextLevel == nil then
				entry.Info.Text = `<b>{definition.DisplayName}</b>  MAX\n{describe(upgradeId, current)}`
				entry.Label.Text = "MAX"
				entry.Button.BackgroundColor3 = Theme.Colors.InkSoft
			else
				local affordable = view.Klunks >= nextLevel.Price
				entry.Info.Text = `<b>{definition.DisplayName}</b>  {level}/{#definition.Levels}\n{describe(upgradeId, current)} -> {describe(upgradeId, nextLevel.Value)}`
				entry.Label.Text = KlunksFormat.Format(nextLevel.Price)
				entry.Button.BackgroundColor3 = if affordable then Theme.Colors.Accent else Theme.Colors.InkSoft
			end
		end
	end

	return { Render = render }
end

return UpgradesTab
