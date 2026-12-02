--!strict
--[[
	Dealer: the Scrap Dealer window (opened with the booth's prompt, R / Y / tap).

	  SELL      every item in your hands and base storage with its price; tap rows to select,
	            SELL sells the selection, SELL ALL sells everything sellable (tap twice to
	            confirm). The total shown uses the same prices as the server (Util/ItemValue).
	  SHOP      Config/ShopConfig entries by category; locked ones show the level they need.
	  UPGRADES  cards like the chest: three rows of Robux offers (machine boosts, walk boosts, the
	            +20% pass and Klunks), then Config/PlayerUpgrades (level, dots, now -> next, price).
	Every action sends only ids plus a fresh request id; the server decides the result.
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage.Shared.Config.EconomyConfig)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local MonetizationConfig = require(ReplicatedStorage.Shared.Config.MonetizationConfig)
local PlayerUpgrades = require(ReplicatedStorage.Shared.Config.PlayerUpgrades)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local ItemValue = require(ReplicatedStorage.Shared.Util.ItemValue)
local BackpackModels = require(ReplicatedStorage.Shared.Util.BackpackModels)
local KlunksFormat = require(ReplicatedStorage.Shared.Util.KlunksFormat)

local ItemCell = require(script.Parent.Parent.UI.ItemCell)
local NotifyController = require(script.Parent.Parent.NotifyController)
local ShopArt = require(script.Parent.Parent.UI.ShopArt)
local Theme = require(script.Parent.Parent.UI.Theme)
local UpgradeModels = require(script.Parent.Parent.UI.UpgradeModels)
local Window = require(script.Parent.Window)
local ShopController = require(script.Parent.Parent.ShopController)

export type Source = {
	Carried: () -> { { Uid: string, Id: string } },
	Stored: () -> { [string]: { id: string, acquiredAt: number } },
	Balance: () -> number,
}

export type Dealer = {
	Open: (gamepad: boolean) -> (),
	Close: () -> (),
	IsOpen: () -> boolean,
	Refresh: () -> (),
}

local Dealer = {}

local CONFIRM_SECONDS = 3
-- The Robux offers on top of the UPGRADES tab: one row each (everything else is in the R$ shop).
local ROBUX_ROWS = {
	{ { Product = "SpeedBoost" }, { Product = "SpeedBoost3h" }, { Product = "SpeedBoost12h" } }, -- machine x2: 30 min, 3 h, 12 h
	{ { Product = "WalkBoost30m" }, { Product = "WalkBoost3h" }, { Product = "WalkBoost12h" } }, -- walk boost: 30 min, 3 h, 12 h
	{ { Pass = "FastMachine" }, { Product = "Klunks5k" }, { Product = "Klunks25k" }, { Product = "Klunks100k" } }, -- +20% pass, money
}

-- Card colour of each upgrade (UPGRADES tab).
local UPGRADE_COLORS: { [string]: Color3 } = {
	CarryCapacity = Color3.fromRGB(255, 150, 50),
	WalkSpeed = Color3.fromRGB(80, 190, 255),
	PickupRange = Color3.fromRGB(120, 210, 90),
	Haggler = Color3.fromRGB(255, 200, 50),
}

local function newRequestId(): string
	return HttpService:GenerateGUID(false)
end

local function playerLevel(): number
	local level = Players.LocalPlayer:GetAttribute("Level")
	return if type(level) == "number" then level else 1
end

local function upgradeLevel(id: string): number
	local level = Players.LocalPlayer:GetAttribute(`Upgrade_{id}`)
	return if type(level) == "number" then level else 1
end

local function formatUpgradeValue(id: string, value: number): string
	if id == "CarryCapacity" then
		return `{GameConfig.Carry.MaxJunk + value} slots`
	elseif id == "Haggler" then
		return `+{math.floor(value * 100 + 0.5)}%`
	elseif id == "WalkSpeed" then
		return `{value} speed`
	elseif id == "PickupRange" then
		return `{value} studs`
	end
	return `{value} items`
end

function Dealer.Mount(screenGui: ScreenGui, source: Source): Dealer
	local window = Window.Mount(screenGui, "DealerWindow", "SCRAP DEALER", { "SELL", "SHOP", "UPGRADES" })
	local selected: { [string]: boolean } = {}
	local confirmUntil = 0

	-- Footer (SELL tab only)
	local summary = Theme.Label({
		Name = "Summary",
		Text = "",
		Size = UDim2.new(0.5, 0, 1, 0),
		Font = Theme.FontBody,
		MinTextSize = 11,
		MaxTextSize = 17,
		XAlignment = Enum.TextXAlignment.Left,
		Parent = window.Footer,
	})
	local sellButton, sellLabel = Window.SmallButton(window.Footer, "SELL", Theme.Colors.Success,
		UDim2.new(0.22, 0, 0, 46), UDim2.new(0.74, 0, 0.5, 0), Vector2.new(1, 0.5))
	local sellAllButton, sellAllLabel = Window.SmallButton(window.Footer, "SELL ALL", Theme.Colors.Accent,
		UDim2.new(0.24, 0, 0, 46), UDim2.new(1, 0, 0.5, 0), Vector2.new(1, 0.5))

	local function sellableEntries(): { { Uid: string, Id: string, Where: string, Price: number } }
		local list = {}
		for _, entry in source.Carried() do
			table.insert(list, { Uid = entry.Uid, Id = entry.Id, Where = "HANDS", Price = ItemValue.SellPrice(entry.Id) })
		end
		return list -- only what you carry: chest items have to be brought here
	end

	local function bonusOf(total: number): number
		return ItemValue.HagglerBonus(total, PlayerUpgrades.ValueAt("Haggler", upgradeLevel("Haggler")))
	end

	local function renderSell()
		local list = window.Content("SELL")
		Window.Clear(list)
		local entries = sellableEntries()
		local present: { [string]: boolean } = {}
		local function updateSummary()
			local count, total = 0, 0
			for _, entry in entries do
				if selected[entry.Uid] and entry.Price > 0 then
					count += 1
					total += entry.Price
				end
			end
			local bonus = bonusOf(total)
			summary.Text = `{count} selected  ·  you get {KlunksFormat.Format(total + bonus)}` .. (if bonus > 0 then `  (+{KlunksFormat.Format(bonus)} Haggler)` else "")
			sellButton.AutoButtonColor = count > 0
		end
		if #entries == 0 then
			Window.Header(list, 1, "Your hands are empty - bring items from the yard or your chest!")
		else
			Window.Header(list, 1, "IN YOUR HANDS  ·  tap items to select them")
			local grid = ItemCell.Grid(list, 2, screenGui.AbsoluteSize.Y < 500)
			for index, entry in entries do
				present[entry.Uid] = true
				local forSale = entry.Price > 0
				local cell = ItemCell.New(grid, index, entry.Id, if forSale then KlunksFormat.Format(entry.Price) else "NOT FOR SALE",
					if forSale then nil else Color3.fromRGB(190, 196, 210))
				cell.SetSelected(selected[entry.Uid] == true)
				if forSale then
					cell.Root.Activated:Connect(function()
						selected[entry.Uid] = if selected[entry.Uid] then nil else true
						cell.SetSelected(selected[entry.Uid] == true)
						updateSummary()
					end)
				end
			end
		end
		for uid in selected do
			if not present[uid] then
				selected[uid] = nil
			end
		end
		updateSummary()
		sellLabel.Text = "SELL"
		if os.clock() > confirmUntil then
			sellAllLabel.Text = "SELL ALL"
		end
	end

	sellButton.Activated:Connect(function()
		local uids = {}
		for uid in selected do
			table.insert(uids, uid)
			if #uids >= EconomyConfig.MaxItemsPerSale then
				break
			end
		end
		if #uids == 0 then
			return
		end
		Remotes.GetEvent("SellItems"):FireServer(newRequestId(), uids)
		table.clear(selected)
	end)

	sellAllButton.Activated:Connect(function()
		local now = os.clock()
		if now > confirmUntil then
			-- First tap: every sellable item turns green (selected) and the button asks to confirm.
			local total = 0
			for _, entry in sellableEntries() do
				total += entry.Price
				if entry.Price > 0 then
					selected[entry.Uid] = true
				end
			end
			confirmUntil = now + CONFIRM_SECONDS
			renderSell()
			sellAllLabel.Text = `SURE? {KlunksFormat.Format(total + bonusOf(total))}`
			task.delay(CONFIRM_SECONDS, function()
				if os.clock() >= confirmUntil then
					sellAllLabel.Text = "SELL ALL"
				end
			end)
			return
		end
		confirmUntil = 0
		sellAllLabel.Text = "SELL ALL"
		local uids = {}
		for _, entry in sellableEntries() do
			if entry.Price > 0 and #uids < EconomyConfig.MaxItemsPerSale then
				table.insert(uids, entry.Uid)
			end
		end
		if #uids > 0 then
			Remotes.GetEvent("SellItems"):FireServer(newRequestId(), uids)
			table.clear(selected)
		end
	end)

	local function renderShop()
		local list = window.Content("SHOP")
		Window.Clear(list)
		local balance = source.Balance()
		local level = playerLevel()
		local capacity = Players.LocalPlayer:GetAttribute("CarryMax")
		local handsFull = #source.Carried() >= (if type(capacity) == "number" then capacity else GameConfig.Carry.MaxJunk)
		local small = screenGui.AbsoluteSize.Y < 500
		local order = 0
		if handsFull then
			order += 1
			Window.Header(list, order, "Your hands are full - sell or store something to buy")
		end
		for _, category in ShopConfig.Categories do
			order += 1
			Window.Header(list, order, string.upper(category))
			order += 1
			local grid = ItemCell.Grid(list, order, small)
			for index, entry in ShopConfig.Entries do
				if entry.Category == category then
					local price = ItemValue.ShopPrice(entry)
					local required = entry.RequiredLevel or 1
					local locked = level < required
					local affordable = balance >= price
					local cell = ItemCell.New(grid, index, entry.ItemId, KlunksFormat.Format(price),
						if affordable then nil else Color3.fromRGB(255, 110, 100))
					cell.SetLocked(if locked then `LV {required}` elseif handsFull then "HANDS FULL" else nil)
					cell.Root.Activated:Connect(function()
						if locked then
							NotifyController.Show(`Reach level {required} to buy this`, "Info")
						elseif handsFull then
							NotifyController.Show("Your hands are full - sell or store something first", "Warning")
						elseif not affordable then
							NotifyController.Show("Not enough money", "Warning")
						else
							Remotes.GetEvent("ShopBuy"):FireServer(newRequestId(), entry.Id)
						end
					end)
				end
			end
		end
	end

	local function renderUpgrades()
		local list = window.Content("UPGRADES")
		Window.Clear(list)
		local balance = source.Balance()
		local level = playerLevel()
		-- Cards in the chest look (UI/ItemCell.Card); smaller on short screens (phones).
		local small = screenGui.AbsoluteSize.Y < 500
		local cardSize = if small then UDim2.fromOffset(118, 158) else UDim2.fromOffset(150, 200)

		-- Robux offers first, one row per group.
		Window.Header(list, 0, "ROBUX")
		for row, offers in ROBUX_ROWS do
			local robuxGrid = ItemCell.Grid(list, row, cardSize)
			for index, offer in offers do
				local isPass = offer.Pass ~= nil
				local key = if isPass then offer.Pass else offer.Product
				local item: any = if isPass then (MonetizationConfig.GamePasses :: any)[key] else (MonetizationConfig.Products :: any)[key]
				if item == nil or not MonetizationConfig.AllowedFor(Players.LocalPlayer, item) then
					continue
				end
				local id = if isPass then item.GamePassId else item.ProductId
				local owned = isPass and Players.LocalPlayer:GetAttribute(`Pass_{key}`) == true
				local price = ShopController.PriceText(if isPass then "pass" else "product", id, item.PriceRobux)
				local cell = ItemCell.Card(robuxGrid, index, {
					Name = item.DisplayName,
					Model = ShopArt.Model(key),
					Color = ShopArt.Colors(key),
					Badge = if isPass then "PASS" else nil,
					Info = item.Description,
					Price = if owned then "OWNED" elseif id ~= 0 then price else `SOON  {price}`,
					PriceColor = if owned then Color3.fromRGB(120, 230, 140) else Color3.fromRGB(120, 255, 170),
				})
				if owned then
					cell.SetSelected(true)
				end
				cell.Root.Activated:Connect(function()
					if owned then
						NotifyController.Show(`You already own {item.DisplayName}`, "Info")
					elseif isPass then
						ShopController.PromptPass(item)
					else
						ShopController.PromptProduct(item)
					end
				end)
			end
		end

		-- Then the permanent upgrades for Klunks.
		Window.Header(list, 10, "UPGRADES")
		local upgradeGrid = ItemCell.Grid(list, 11, cardSize)
		for index, upgrade in PlayerUpgrades.List do
			local current = upgradeLevel(upgrade.Id)
			local total = #upgrade.Levels
			local nextLevel = upgrade.Levels[current + 1]
			local now = formatUpgradeValue(upgrade.Id, upgrade.Levels[current].Value)
			local shown = math.min(current + 1, total) -- what the next level looks like
			local required = if nextLevel ~= nil then nextLevel.RequiredLevel or 1 else 1
			local affordable = nextLevel ~= nil and balance >= nextLevel.Price
			local cell = ItemCell.Card(upgradeGrid, index, {
				Name = upgrade.DisplayName,
				Model = if upgrade.Id == "CarryCapacity" then BackpackModels.Build(shown) else UpgradeModels.Build(upgrade.Id, shown),
				Color = UPGRADE_COLORS[upgrade.Id] or Theme.Colors.Ice,
				Badge = `Lv {current}/{total}`,
				Pips = { current, total },
				Info = if nextLevel ~= nil then `{now} -> {formatUpgradeValue(upgrade.Id, nextLevel.Value)}` else `{now}  ·  MAX`,
				Price = if nextLevel == nil then "MAXED" else KlunksFormat.Format(nextLevel.Price),
				PriceColor = if nextLevel == nil then Color3.fromRGB(120, 230, 140) elseif affordable then nil else Color3.fromRGB(255, 110, 110),
			})
			if nextLevel == nil then
				cell.SetSelected(true)
			elseif level < required then
				cell.SetLocked(`LV {required}`)
			end
			cell.Root.Activated:Connect(function()
				if nextLevel == nil then
					NotifyController.Show(`{upgrade.DisplayName} is maxed out`, "Info")
				elseif level < required then
					NotifyController.Show(`Reach level {required} to buy this`, "Info")
				elseif not affordable then
					NotifyController.Show("Not enough money", "Warning")
				else
					Remotes.GetEvent("PlayerUpgradeBuy"):FireServer(newRequestId(), upgrade.Id)
				end
			end)
		end
	end

	local function refresh()
		if not window.IsOpen() then
			return
		end
		local tab = window.CurrentTab()
		window.Footer.Visible = tab == "SELL"
		if tab == "SELL" then
			renderSell()
		elseif tab == "SHOP" then
			renderShop()
		else
			renderUpgrades()
		end
	end
	window.TabChanged.Event:Connect(refresh)

	return {
		Open = function(gamepad: boolean)
			window.Open(nil, gamepad)
			refresh()
		end,
		Close = window.Close,
		IsOpen = window.IsOpen,
		Refresh = refresh,
	}
end

return Dealer
