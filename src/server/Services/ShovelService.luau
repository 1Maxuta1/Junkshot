--!strict
--[[
	ShovelService: the Frostbite Shovel (cosmetic "toolskin_frostbite", Starter Pack) digs up one
	Rare item every COOLDOWN seconds (remote ShovelDig, client/ShovelController).

	  Where paid random items are allowed (player attribute PaidRandomAllowed, set by
	  MonetizationService) the item is a random Rare. Elsewhere it is the next one of a fixed
	  rotation through the Rare items, so the paid pack never gives a random result there.
	The item goes into the hands, or lies in front of the player (only for them) when full.
	Saved: profile.Data.Cooldowns.Shovel (server time of the last dig), Cooldowns.ShovelTurn.
	Published: player attribute ShovelReadyAt.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local CarryService = require(script.Parent.CarryService)
local CosmeticsService = require(script.Parent.CosmeticsService)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local InventoryService = require(script.Parent.InventoryService)
local JunkService = require(script.Parent.JunkService)
local RemoteGuard = require(script.Parent.RemoteGuard)
local RewardService = require(script.Parent.RewardService)

local ShovelService = {}

local COSMETIC = "toolskin_frostbite"
local COOLDOWN = 15 * 60
local RARITY = "Rare"
local started = false

local function cooldowns(player: Player): any?
	local data = DataService.GetData(player) :: any
	if data == nil then
		return nil
	end
	if type(data.Cooldowns) ~= "table" then
		data.Cooldowns = {}
	end
	return data.Cooldowns
end

local function publish(player: Player)
	local saved = cooldowns(player)
	local last = if saved ~= nil and type(saved.Shovel) == "number" then saved.Shovel else 0
	player:SetAttribute("ShovelReadyAt", last + COOLDOWN)
end

-- Into the hands, or on the ground in front of the player and only for them.
local function give(player: Player, itemId: string)
	if not CarryService.IsFull(player) and CarryService.AddJunk(player, itemId) then
		return
	end
	local root = CarryService.GetLiveRoot(player)
	local model = if root ~= nil
		then JunkService.SpawnAt(itemId, (root.CFrame * CFrame.new(0, 0, -4)).Position, { ReservedFor = player.UserId, Lifetime = 600 })
		else nil
	if model == nil then
		InventoryService.AddItem(player, itemId) -- no character or no ground: the chest
	end
end

function ShovelService.Dig(player: Player): boolean
	local saved = cooldowns(player)
	if saved == nil or not CosmeticsService.IsOwned(player, COSMETIC) then
		return false
	end
	local now = Workspace:GetServerTimeNow()
	if type(saved.Shovel) == "number" and now - saved.Shovel < COOLDOWN then
		return false
	end
	local itemId: string
	if player:GetAttribute("PaidRandomAllowed") == true then
		itemId = RewardService.RollItem(RARITY)
	else
		local pool = ItemConfig.GetRewardPool(RARITY)
		local turn = (if type(saved.ShovelTurn) == "number" then saved.ShovelTurn else 0) % #pool + 1
		saved.ShovelTurn = turn
		itemId = pool[turn]
	end
	saved.Shovel = now
	give(player, itemId)
	publish(player)
	EconomyService.Message(player, `The shovel dug up: {ItemConfig.GetDisplayName(itemId)}!`, "Success")
	return true
end

function ShovelService.Start()
	assert(not started, "[ShovelService] Start() called twice")
	started = true
	DataService.PlayerLoaded:Connect(publish)
	for _, player in Players:GetPlayers() do
		if DataService.IsLoaded(player) then
			publish(player)
		end
	end
	RemoteGuard.ConnectEvent(Remotes.GetEvent("ShovelDig"), {
		Name = "ShovelDig",
		MaxArgs = 0,
		RateLimit = { MaxRequests = 2, Window = 2 },
		Validate = function(): boolean
			return true
		end,
	}, function(player: Player)
		ShovelService.Dig(player)
	end)
end

return ShovelService
