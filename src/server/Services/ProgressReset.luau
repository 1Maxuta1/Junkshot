--!strict
--[[
	ProgressReset: Studio only (DebugBridge "ResetProgress"), asked for by the owner for testing.

	Sets back to a fresh start:
	  level and XP, the player upgrades and the machine upgrades;
	  everything bought with Robux: cosmetics, pass records, machine boost and bought time, and
	  the chest level the Starter Pack gave (never below what the stored items need). Passes the
	  account still owns on Roblox are not granted again until they are bought again
	  (data.RevokedPasses, see MonetizationService; DebugBridge "GrantPass" gives one back).
	Keeps: Klunks, items, buildings, processed receipts, settings, records and quests.

	Nothing is changed when it cannot be done safely. Press Stop right after: leaving saves it.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local BaseConfig = require(ReplicatedStorage.Shared.Config.BaseConfig)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local MonetizationConfig = require(ReplicatedStorage.Shared.Config.MonetizationConfig)

local DataService = require(script.Parent.DataService)

local ProgressReset = {}

function ProgressReset.Run(player: Player): string
	if not RunService:IsStudio() then
		return "Only in Studio"
	end
	if ServerScriptService:GetAttribute("TestStore") == true then
		return "TestStore is on: nothing would be saved. Stop, set TestStore to false, press Play and run it again."
	end
	local data = DataService.GetData(player) :: any
	if data == nil then
		return "The profile is not loaded yet"
	end
	local carried = if type(data.Carry) == "table" then #data.Carry else 0
	if carried > GameConfig.Carry.MaxJunk then
		-- Without the bigger backpack the extra items would be lost on the next load.
		return `Put items into your chest first: keep at most {GameConfig.Carry.MaxJunk} in your hands (now {carried})`
	end

	local starter = type(data.Entitlements) == "table" and data.Entitlements.StarterPack ~= nil
	-- A chest above the pack's level was bought with Klunks: that one stays.
	if starter and type(data.Base) == "table"
		and (data.Base.ChestLevel or 1) <= MonetizationConfig.GamePasses.StarterPack.Grant.ChestLevel
	then
		local stored = 0
		for _ in data.Items or {} do
			stored += 1
		end
		for level, info in BaseConfig.Chest.Levels do
			if info.Capacity >= stored then
				data.Base.ChestLevel = math.min(level, data.Base.ChestLevel or level)
				break
			end
		end
	end

	if type(data.Progress) == "table" then
		data.Progress.Level, data.Progress.XP, data.Progress.Discovered = 1, 0, {}
	end
	data.PlayerUpgrades = {}
	local machine = data.Machine
	if type(machine) == "table" then
		machine.Upgrades.Speed, machine.Upgrades.Storage, machine.Upgrades.Level = 1, 1, 1
		machine.BoostUntil, machine.SkipSeconds, machine.InstantCredits = 0, 0, 0
	end
	data.Cosmetics = { Owned = {}, Equipped = {} }
	data.Entitlements = {}
	local revoked: { [string]: boolean } = {}
	for key in MonetizationConfig.GamePasses do
		revoked[key] = true
		player:SetAttribute(`Pass_{key}`, nil)
	end
	data.RevokedPasses = revoked
	return "Reset done. Press Stop now to save it."
end

return ProgressReset
