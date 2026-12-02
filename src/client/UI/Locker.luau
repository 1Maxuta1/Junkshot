--!strict
--[[
	Locker: the cosmetics as cards with EQUIP / TAKE OFF. Used by the BAG window (only what you
	own) and by the shop's COSMETICS tab (everything, with where to get the rest). The server
	decides what may be worn (CosmeticEquip).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticsConfig = require(ReplicatedStorage.Shared.Config.CosmeticsConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Showcase = require(script.Parent.Showcase)
local Theme = require(script.Parent.Theme)

local NAMES: { [string]: string } = {
	Backpack = "BACKPACK", Companion = "COMPANION", ToolSkin = "SHOVEL", Title = "TITLE",
	Nickname = "NICKNAME", Aura = "TRAILS", Machine = "MACHINE",
}

local Locker = {}

function Locker.Render(list: GuiObject, ownedOnly: boolean)
	local player = Players.LocalPlayer
	local ownedText = player:GetAttribute("CosmeticsOwned")
	local owned: { [string]: boolean } = {}
	if type(ownedText) == "string" then
		for _, id in string.split(ownedText, ",") do
			owned[id] = true
		end
	end
	local order = 0
	for _, category in CosmeticsConfig.Categories do
		local shown = {}
		for _, cosmetic in CosmeticsConfig.List do
			if cosmetic.Category == category and (owned[cosmetic.Id] or not ownedOnly) then
				table.insert(shown, cosmetic)
			end
		end
		if #shown == 0 then
			continue
		end
		order += 1
		local header = Theme.Label({ Name = `Header{order}`, Text = NAMES[category] or string.upper(category), Size = UDim2.new(1, -10, 0, 24),
			Color = Theme.Colors.AccentDark, MinTextSize = 12, MaxTextSize = 20, XAlignment = Enum.TextXAlignment.Left, Parent = list })
		header.LayoutOrder = order
		order += 1
		local grid = Showcase.Grid(list, order)
		local equipped = player:GetAttribute(`Equipped_{category}`)
		for index, cosmetic in shown do
			local mine, wearing = owned[cosmetic.Id] == true, equipped == cosmetic.Id
			Showcase.Card(grid, index, {
				Art = cosmetic.Id,
				Title = cosmetic.DisplayName,
				Subtitle = cosmetic.Description,
				Shine = wearing,
				Button = if not mine
					then { Text = cosmetic.Exclusive or "LOCKED", Color = Theme.Colors.InkSoft }
					else {
						Text = if wearing then "TAKE OFF" else "EQUIP",
						Color = if wearing then Theme.Colors.Danger else Theme.Colors.Success,
						OnClick = function()
							Remotes.GetEvent("CosmeticEquip"):FireServer(category, if wearing then "" else cosmetic.Id)
						end,
					},
			})
		end
	end
	if order == 0 then
		local empty = Theme.Label({ Name = "Empty", Text = "Nothing here yet - visit the shop!", Size = UDim2.new(1, -10, 0, 60),
			Color = Theme.Colors.InkSoft, MinTextSize = 12, MaxTextSize = 22, Parent = list })
		empty.LayoutOrder = 1
	end
end

return Locker
