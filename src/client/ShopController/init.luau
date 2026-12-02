--!strict
--[[
	ShopController: the Robux shop and the cosmetics locker (one window, "R$ SHOP" button).

	  FEATURED / PACKS   the Starter Pack card: price, every reward marked PERMANENT or COSMETIC,
	                     BUY -> Roblox's own purchase prompt, OWNED once the SERVER confirmed
	                     ownership (Player attribute "Pass_StarterPack"); never before.
	  PASSES             other Game Passes.
	  COSMETICS          every cosmetic: EQUIP / TAKE OFF for owned ones (CosmeticEquip remote; the
	                     server refuses unowned ones), where locked ones come from.
	  BOOSTS             Developer Products (future-ready).
	Products with id 0 show "COMING SOON" and cannot be prompted. Prices come from Roblox
	(GetProductInfo) when an id is set; the config price is only a fallback. Only one purchase
	prompt at a time (the button is locked until Roblox reports the prompt closed).
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticsConfig = require(ReplicatedStorage.Shared.Config.CosmeticsConfig)
local MonetizationConfig = require(ReplicatedStorage.Shared.Config.MonetizationConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local InputController = require(script.Parent.InputController)
local NotifyController = require(script.Parent.NotifyController)
local Theme = require(script.Parent.UI.Theme)
local Locker = require(script.Parent.UI.Locker)
local ShopArt = require(script.Parent.UI.ShopArt)
local UpgradeReveal = require(script.Parent.UI.UpgradeReveal)
local Showcase = require(script.Parent.UI.Showcase)
local Window = require(script.Parent.EconomyController.Window)

local ShopController = {}

local localPlayer = Players.LocalPlayer
local TABS = { "FEATURED", "PACKS", "PASSES", "TRAILS", "KLUNKS", "BOOSTS", "COSMETICS" }
local PROMPT_TIMEOUT = 60

local promptOpenUntil = 0
local prices: { [string]: number } = {} -- "pass:<id>" / "product:<id>" -> Robux
local offSale: { [string]: boolean } = {} -- the same keys, when Roblox says it is not for sale

local function priceText(kind: string, id: number, fallback: number?): string
	if id == 0 then
		return if fallback ~= nil and fallback > 0 then `R$ {fallback}` else ""
	end
	local key = `{kind}:{id}`
	local known = prices[key]
	if known ~= nil then
		return `R$ {known}`
	end
	task.spawn(function()
		local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id,
			if kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
		if ok and type(info) == "table" then
			offSale[key] = info.IsForSale == false
		end
		if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
			prices[key] = info.PriceInRobux
		end
	end)
	return if fallback ~= nil and fallback > 0 then `R$ {fallback}` else "R$ ..."
end

local function promptPass(pass: any)
	if not MonetizationConfig.AllowedFor(localPlayer, pass) then
		return
	end
	if pass.GamePassId == 0 then
		NotifyController.Show("Coming soon!", "Info")
		return
	end
	if os.clock() < promptOpenUntil then
		return -- a prompt is already open
	end
	promptOpenUntil = os.clock() + PROMPT_TIMEOUT
	MarketplaceService:PromptGamePassPurchase(localPlayer, pass.GamePassId)
end

local function promptProduct(product: any)
	if not MonetizationConfig.AllowedFor(localPlayer, product) then
		return
	end
	if product.ProductId == 0 or product.Handler == nil then
		NotifyController.Show("Coming soon!", "Info")
		return
	end
	if os.clock() < promptOpenUntil then
		return
	end
	promptOpenUntil = os.clock() + PROMPT_TIMEOUT
	MarketplaceService:PromptProductPurchase(localPlayer, product.ProductId)
end

-- For other windows that sell the same things (the Scrap Dealer).
ShopController.PriceText = priceText
ShopController.PromptPass = promptPass
ShopController.PromptProduct = promptProduct

-- The shop's button: a running rainbow, a white rim, a twinkling star and a little hop now
-- and then, so that it asks to be pressed.
local function rainbowButton(button: TextButton)
	button:SetAttribute("Dressed", true) -- ButtonStyleController would put its own gradient on it
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 20
	gradient.Parent = button
	local rim = button:FindFirstChildOfClass("UIStroke")
	if rim ~= nil then
		rim.Color = Color3.new(1, 1, 1)
		rim.Thickness = 3
	end
	local star = Theme.Label({ Name = "Star", Text = "✦", Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, -4, 0, 2),
		AnchorPoint = Vector2.new(0.5, 0.5), Color = Color3.fromRGB(255, 245, 160), MinTextSize = 14, MaxTextSize = 20, Parent = button })
	Theme.TextStroke(star, Theme.Colors.Ink, 1.5)
	local scale = Instance.new("UIScale")
	scale.Parent = button
	local wait = 0
	RunService.Heartbeat:Connect(function(dt: number)
		wait += dt
		if wait < 1 / 30 then
			return
		end
		wait = 0
		local t = os.clock()
		local points = {}
		for index = 0, 6 do
			local hue = (index / 6 - t * 0.35) % 1
			-- a white glint runs across with the colors
			local glint = math.max(0, 1 - math.abs(index / 6 - (t * 0.6 % 2)) * 5)
			points[index + 1] = ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(hue, 0.78 * (1 - glint), 1))
		end
		gradient.Color = ColorSequence.new(points)
		star.Rotation = t * 90 % 360
		star.TextTransparency = 0.35 + math.sin(t * 5) * 0.35
		local beat = t % 3
		scale.Scale = 1 + (if beat < 0.45 then math.abs(math.sin(beat / 0.45 * math.pi * 2)) * 0.12 else 0)
	end)
end

-- The full-screen "thank you" moment of a purchase (the same as for upgrades).
local function celebrate(key: string)
	local entry = (MonetizationConfig.GamePasses :: any)[key] or (MonetizationConfig.Products :: any)[key]
	local model = ShopArt.Model(key)
	if entry == nil or model == nil then
		return
	end
	local color = ShopArt.Colors(key)
	UpgradeReveal.Sparks(localPlayer, color)
	UpgradeReveal.Show({ Model = model, Head = "THANK YOU!", Name = entry.DisplayName, Detail = entry.Description, Color = color, Seconds = 5 })
end

local function keyOf(list: any, field: string, id: number): string?
	for key, entry in list do
		if entry[field] == id then
			return key
		end
	end
	return nil
end

local function mount()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "JunkshotShop"
	screenGui.ResetOnSpawn = false
	screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	screenGui.DisplayOrder = 8

	local justBought: { [string]: number } = {}
	local open = Window.HudButton("JunkshotShopButton", "R$ SHOP", Color3.new(1, 1, 1), UDim2.new(0, 86, 0, 38),
		UDim2.new(1, -180, 0, 46))
	rainbowButton(open)
	local window = Window.Mount(screenGui, "ShopWindow", "SHOP", TABS)

	local ROBUX = utf8.char(0xE002) -- Roblox's own Robux symbol

	-- The buy button of a pass or product: owned / the price / soon.
	local function offer(kind: string, entry: any, owned: boolean): any
		local id = if kind == "pass" then entry.GamePassId else entry.ProductId
		local available = id ~= 0 and (kind == "pass" or entry.Handler ~= nil)
		if owned then
			return { Text = "OWNED", Color = Theme.Colors.InkSoft }
		end
		local price = string.gsub(priceText(kind, id, entry.PriceRobux), "R%$%s*", "")
		local buyable = available and not offSale[`{kind}:{id}`]
		return {
			Text = if buyable then `{ROBUX} {price}` else "SOON",
			Color = if buyable then Color3.fromRGB(30, 196, 96) else Theme.Colors.InkSoft,
			OnClick = function()
				if kind == "pass" then
					promptPass(entry)
				else
					promptProduct(entry)
				end
			end,
		}
	end

	local BADGES: { [string]: string } = { StarterPack = "POPULAR", AuroraPass = "NEW", TrailRainbow = "BEST", Klunks100k = "BEST",
		SpeedBoost3h = "POPULAR", SpeedBoost12h = "BEST", WalkBoost3h = "POPULAR", WalkBoost12h = "BEST" }

	local function passSpec(key: string): any
		local pass = (MonetizationConfig.GamePasses :: any)[key]
		local lines = {}
		for _, reward in pass.Rewards or {} do
			table.insert(lines, reward.Text)
		end
		return {
			Art = key,
			Title = pass.DisplayName,
			Subtitle = pass.Description,
			Lines = lines,
			Badge = BADGES[key],
			Shine = pass.Featured or key == "TrailRainbow",
			Button = offer("pass", pass, localPlayer:GetAttribute(`Pass_{key}`) == true),
		}
	end

	-- Passes the player may be offered, cheapest first.
	local function passKeys(filter: (pass: any) -> boolean): { string }
		local keys = {}
		for key, pass in MonetizationConfig.GamePasses do
			if filter(pass) and MonetizationConfig.AllowedFor(localPlayer, pass) then
				table.insert(keys, key)
			end
		end
		table.sort(keys, function(a: string, b: string)
			return (MonetizationConfig.GamePasses :: any)[a].PriceRobux < (MonetizationConfig.GamePasses :: any)[b].PriceRobux
		end)
		return keys
	end

	local function render()
		if not window.IsOpen() then
			return
		end
		local tab = window.CurrentTab()
		local list = window.Content(tab)
		Window.Clear(list)
		if tab == "FEATURED" then
			local order = 0
			for _, key in { "StarterPack", "AuroraPass", "TrailRainbow" } do
				if MonetizationConfig.AllowedFor(localPlayer, (MonetizationConfig.GamePasses :: any)[key]) then
					order += 1
					Showcase.Banner(list, order, passSpec(key))
				end
			end
		elseif tab == "PACKS" or tab == "PASSES" then
			local category = if tab == "PACKS" then "StarterPacks" else "GamePasses"
			for order, key in passKeys(function(pass)
				return pass.Category == category
			end) do
				Showcase.Banner(list, order, passSpec(key))
			end
		elseif tab == "TRAILS" then
			local grid = Showcase.Grid(list, 1)
			for order, key in passKeys(function(pass)
				return pass.Category == "Trails"
			end) do
				Showcase.Card(grid, order, passSpec(key))
			end
		elseif tab == "COSMETICS" then
			Locker.Render(list, false)
		elseif tab == "BOOSTS" or tab == "KLUNKS" then
			local products = {}
			for _, product in MonetizationConfig.Products do
				if product.Category == (if tab == "KLUNKS" then "Currency" else "Boosts") and product.Handler ~= nil
					and MonetizationConfig.AllowedFor(localPlayer, product)
				then
					table.insert(products, product)
				end
			end
			table.sort(products, function(a: any, b: any)
				if a.Handler ~= b.Handler then
					return a.Handler == "SpeedBoost"
				end
				return (a.PriceRobux or 0) < (b.PriceRobux or 0)
			end)
			local grid = Showcase.Grid(list, 1)
			for order, product in products :: any do
				Showcase.Card(grid, order, {
					Art = product.Key,
					Title = product.DisplayName,
					Subtitle = product.Description,
					Badge = BADGES[product.Key],
					Shine = product.Key == "Klunks100k" or product.Key == "SpeedBoost12h" or product.Key == "WalkBoost12h",
					Button = offer("product", product, false),
				})
			end
		end
	end
	window.TabChanged.Event:Connect(render)

	open.Activated:Connect(function()
		if window.IsOpen() then
			window.Close()
		else
			window.Open("FEATURED", InputController.GetInputKind() == "Gamepad")
			render()
		end
	end)

	-- The server decides ownership; redraw when it publishes something new.
	localPlayer.AttributeChanged:Connect(function(name: string)
		if string.sub(name, 1, 5) == "Pass_" or name == "PaidRandomAllowed" or name == "CosmeticsOwned" or string.sub(name, 1, 9) == "Equipped_" then
			render()
			if string.sub(name, 1, 5) == "Pass_" and localPlayer:GetAttribute(name) == true then
				-- Only right after a purchase here, not when the pass is confirmed on joining.
				local key = string.sub(name, 6)
				if justBought[key] ~= nil and os.clock() - justBought[key] < 60 then
					justBought[key] = nil
					celebrate(key)
				end
			end
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		if player == localPlayer then
			promptOpenUntil = 0 -- the prompt closed (the server re-checks ownership itself)
			local key = keyOf(MonetizationConfig.GamePasses, "GamePassId", passId)
			if purchased and key ~= nil then
				if localPlayer:GetAttribute(`Pass_{key}`) == true then
					celebrate(key)
				else
					justBought[key] = os.clock() -- shown when the server confirms it
				end
			end
		end
	end)
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, productId: number, purchased: boolean)
		if userId == localPlayer.UserId then
			promptOpenUntil = 0
			local key = keyOf(MonetizationConfig.Products, "ProductId", productId)
			if purchased and key ~= nil then
				celebrate(key)
			end
		end
	end)
	-- Studio: DebugBridge "PreviewPurchase" shows the moment without buying anything.
	Remotes.GetEvent("PurchaseFx").OnClientEvent:Connect(function(key: any)
		if type(key) == "string" then
			celebrate(key)
		end
	end)

	screenGui.Parent = localPlayer:WaitForChild("PlayerGui")
end

function ShopController.Start()
	task.spawn(mount)
end

return ShopController
