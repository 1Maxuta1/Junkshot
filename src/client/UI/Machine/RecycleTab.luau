--!strict
--[[
	RecycleTab: pick one carried item and recycle it into a random reward
	(rarity chances: DropTables.RecycleFor the chosen item, rolled on the server).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DropTables = require(ReplicatedStorage.Shared.Config.DropTables)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local MachineConfig = require(ReplicatedStorage.Shared.Config.MachineConfig)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Recipes = require(ReplicatedStorage.Shared.Config.Recipes)
local Theme = require(script.Parent.Parent.Theme)
local Widgets = require(script.Parent.Widgets)

local RecycleTab = {}

local inRecipes: { [string]: boolean } = {}
for _, recipe in Recipes.List do
	for _, ingredient in recipe.Ingredients do
		inRecipes[ingredient.Id] = true
	end
end

-- What an item that cannot be recycled is good for.
local function otherUse(itemId: string): string
	return if inRecipes[itemId] then "Only for crafting or the Wish Furnace" else "Only for the Wish Furnace"
end

function RecycleTab.Mount(container: Frame, actions: Widgets.Actions, durationFor: (base: number) -> number): Widgets.Tab
	local grid = Widgets.CardGrid(container, "Items", UDim2.fromScale(0.7, 1), UDim2.fromScale(0, 0), Vector2.new(0.31, 0.46))

	local empty = Theme.Label({
		Name = "Empty",
		Text = "Your hands are empty.\nPick up junk in the yard!",
		Size = UDim2.fromScale(0.7, 0.6),
		Position = UDim2.fromScale(0, 0.2),
		Color = Theme.Colors.InkSoft,
		MinTextSize = 13,
		MaxTextSize = 22,
		Parent = container,
	})

	local odds = Theme.Label({
		Name = "Odds",
		Text = "",
		Size = UDim2.fromScale(0.28, 0.62),
		Position = UDim2.fromScale(0.72, 0),
		Color = Theme.Colors.InkSoft,
		Font = Theme.FontBody,
		MinTextSize = 10,
		MaxTextSize = 15,
		XAlignment = Enum.TextXAlignment.Left,
		Parent = container,
	})
	odds.TextYAlignment = Enum.TextYAlignment.Top
	odds.RichText = true
	-- The odds of the chosen item; better than a Common's are marked with an arrow.
	local function showOdds(itemId: string?)
		if itemId ~= nil and not ItemConfig.CanBeRecycled(itemId) then
			odds.Text = otherUse(itemId)
			return
		end
		local inputRarity = if itemId ~= nil then ItemConfig.GetRarity(itemId) or "Common" else "Common"
		local chances = DropTables.RecycleFor(inputRarity)
		local lines = {
			string.format('<b>Rewards</b> for <font color="#%s"><b>%s</b></font>', Rarities.GetColor(inputRarity):ToHex(), inputRarity),
		}
		for _, rarity in Rarities.Order do
			local chance = chances[rarity] or 0
			local better = rarity ~= "Common" and chance > (DropTables.Recycle[rarity] or 0)
			table.insert(lines, string.format('<font color="#%s">%s</font> %g%%%s', Rarities.GetColor(rarity):ToHex(), rarity, chance, if better then ' <font color="#3cc860">▲</font>' else ""))
		end
		odds.Text = table.concat(lines, "\n")
	end
	showOdds(nil)

	local button, label = Widgets.Button({
		Name = "Recycle",
		Text = "RECYCLE",
		Size = UDim2.fromScale(0.28, 0.32),
		Position = UDim2.fromScale(0.72, 1),
		AnchorPoint = Vector2.new(0, 1),
		MinSize = Vector2.new(110, 48),
		Parent = container,
	})

	local selected: string? = nil
	local cards: { [string]: Widgets.ItemCard } = {}
	local key = ""
	local canStart = false

	button.Activated:Connect(function()
		if canStart and selected ~= nil then
			actions.Recycle(selected)
		end
	end)

	local lastView: Widgets.View? = nil

	local function render(view: Widgets.View)
		lastView = view
		-- Newest first (what you just took is on top); what cannot be recycled comes after.
		local recyclable, others = {}, {}
		for index = #view.Carried, 1, -1 do
			local entry = view.Carried[index]
			table.insert(if ItemConfig.CanBeRecycled(entry.Id) then recyclable else others, entry)
		end
		local shown = table.clone(recyclable)
		for _, entry in others do
			table.insert(shown, entry)
		end
		local newKey = Widgets.Key(shown)
		if newKey ~= key then
			key = newKey
			Widgets.Clear(grid)
			table.clear(cards)
			for index, entry in shown do
				local uid = entry.Uid
				local card = Widgets.ItemCard(grid, entry.Id, index, function()
					selected = uid
					RecycleTab.Selected()
				end)
				cards[uid] = card
				if not ItemConfig.CanBeRecycled(entry.Id) then
					card.Veil.Visible = true
					card.Badge.Text = "🔒"
					local tag = Theme.Label({
						Name = "Use",
						Text = if inRecipes[entry.Id] then "CRAFT  ·  WISH FURNACE" else "WISH FURNACE",
						Size = UDim2.fromScale(0.94, 0.24),
						Position = UDim2.fromScale(0.5, 0.42),
						AnchorPoint = Vector2.new(0.5, 0.5),
						Color = Theme.Colors.White,
						MinTextSize = 8,
						MaxTextSize = 14,
						Parent = card.Button,
					})
					tag.ZIndex = 5
					tag.TextWrapped = true
					Theme.TextStroke(tag, Theme.Colors.Ink, 2)
				end
			end
		end
		if selected == nil or cards[selected] == nil then
			selected = if recyclable[1] ~= nil then recyclable[1].Uid else nil
		end
		for cardUid, card in cards do
			card.SetSelected(cardUid == selected)
		end
		local chosen: string? = nil
		for _, entry in shown do
			if entry.Uid == selected then
				chosen = entry.Id
			end
		end
		showOdds(chosen)
		empty.Visible = #shown == 0

		local busy = view.SlotsUsed >= view.Slots
		local full = #view.Output + view.SlotsUsed >= view.OutputCapacity
		local allowed = chosen ~= nil and ItemConfig.CanBeRecycled(chosen)
		canStart = allowed and not busy and not full
		button.BackgroundColor3 = if canStart then Theme.Colors.Accent else Theme.Colors.InkSoft
		label.Text = if chosen ~= nil and not allowed
			then "CAN'T RECYCLE"
			elseif busy then "BUSY"
			elseif full then "TRAY FULL"
			elseif chosen == nil then "RECYCLE"
			else `RECYCLE\n{Widgets.FormatTime(durationFor((MachineConfig.RecycleDurations :: any)[ItemConfig.GetRarity(chosen) or "Common"]))}`
	end

	-- A card was tapped: odds, outline and button follow at once.
	RecycleTab.Selected = function()
		if lastView ~= nil then
			render(lastView)
		end
	end

	return { Render = render }
end

return RecycleTab
