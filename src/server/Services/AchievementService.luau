--!strict
--[[
	AchievementService: counts what players do and grants achievements (Config/AchievementConfig).

	Saved in profile.Data.Achievements = { Done = { [id] = unix time }, Stats = { [event] = n } }
	(Level is read from the player level, not counted). Published as the Player attribute
	"Achievements" (JSON { Done, Stats }) for the list; a new one fires AchievementFx (id) to its
	owner for the reveal. A configured BadgeId is awarded through BadgeService, and again on every
	join for achievements earned before the badge existed (Roblox ignores badges already owned).
]]

local BadgeService = game:GetService("BadgeService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AchievementConfig = require(ReplicatedStorage.Shared.Config.AchievementConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local CarryService = require(script.Parent.CarryService)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local MachineService = require(script.Parent.MachineService)
local ProgressionService = require(script.Parent.ProgressionService)
local RaceService = require(script.Parent.RaceService)
local ThrowService = require(script.Parent.ThrowService)

local AchievementService = {}

local started = false

local function stateOf(player: Player): any?
	local data = DataService.GetData(player) :: any
	if data == nil then
		return nil
	end
	if type(data.Achievements) ~= "table" then
		data.Achievements = {}
	end
	local state = data.Achievements
	if type(state.Done) ~= "table" then
		state.Done = {}
	end
	if type(state.Stats) ~= "table" then
		state.Stats = {}
	end
	return state
end

local function publish(player: Player)
	local state = stateOf(player)
	if state == nil then
		return
	end
	local done = {}
	for id in state.Done do
		table.insert(done, id)
	end
	local stats = table.clone(state.Stats)
	stats.Level = ProgressionService.GetLevel(player)
	player:SetAttribute("Achievements", HttpService:JSONEncode({ Done = done, Stats = stats }))
end

local function award(player: Player, achievement: AchievementConfig.Achievement)
	if achievement.BadgeId == 0 then
		return
	end
	task.spawn(function()
		local ok, err = pcall(BadgeService.AwardBadge, BadgeService, player.UserId, achievement.BadgeId)
		if not ok then
			warn(`[AchievementService] badge {achievement.Id}: {tostring(err)}`)
		end
	end)
end

-- Grants every achievement whose goal is reached. `announce` = show the reveal (not on joining).
local function check(player: Player, announce: boolean)
	local state = stateOf(player)
	if state == nil then
		return
	end
	local changed = false
	for _, achievement in AchievementConfig.List do
		if state.Done[achievement.Id] == nil then
			local value = if achievement.Event == "Level" then ProgressionService.GetLevel(player) else state.Stats[achievement.Event] or 0
			if value >= achievement.Goal then
				state.Done[achievement.Id] = os.time()
				changed = true
				award(player, achievement)
				if announce then
					Remotes.GetEvent("AchievementFx"):FireClient(player, achievement.Id)
				end
			end
		end
	end
	if changed or announce then
		publish(player)
	end
end

function AchievementService.Count(player: Player, event: string, amount: number?)
	local state = stateOf(player)
	if state == nil then
		return
	end
	state.Stats[event] = (state.Stats[event] or 0) + (amount or 1)
	check(player, true)
end

function AchievementService.Start()
	assert(not started, "[AchievementService] Start() called twice")
	started = true

	CarryService.ItemAdded:Connect(function(player: Player, itemId: string)
		AchievementService.Count(player, "Collect", 1)
		local rarity = ItemConfig.GetRarity(itemId)
		if rarity == "Legendary" or rarity == "Mythic" then
			AchievementService.Count(player, rarity, 1)
		end
	end)
	ThrowService.Landed:Connect(function(player: Player)
		AchievementService.Count(player, "Throw", 1)
	end)
	MachineService.JobFinished:Connect(function(player: Player, _result: any, kind: string?)
		if kind == "Recycle" or kind == "Craft" then
			AchievementService.Count(player, kind, 1)
		elseif kind == "Mythic" then
			AchievementService.Count(player, "Wish", 1)
		end
	end)
	EconomyService.Earned:Connect(function(player: Player, amount: number, reason: string)
		if reason == "Sell" then
			AchievementService.Count(player, "Sell", amount)
		end
	end)
	RaceService.Finished:Connect(function(player: Player, place: number?)
		AchievementService.Count(player, "Race", 1)
		if place == 1 then
			AchievementService.Count(player, "Win", 1)
		end
	end)
	ProgressionService.LevelChanged:Connect(function(player: Player)
		check(player, true)
	end)
	local function loaded(player: Player)
		check(player, false)
		publish(player)
		local state = stateOf(player)
		for id in (if state ~= nil then state.Done else {}) do
			local achievement = AchievementConfig.Get(id)
			if achievement ~= nil then
				award(player, achievement)
			end
		end
	end
	DataService.PlayerLoaded:Connect(loaded)
	for _, player in Players:GetPlayers() do
		if DataService.IsLoaded(player) then
			loaded(player)
		end
	end
end

return AchievementService
