--!strict
--[[
	DataService: owns player profiles (load, session lock, save, release).
	Built on ProfileStore (loleris / MAD STUDIO). API verified against
	https://madstudioroblox.github.io/ProfileStore/api

	Responsibilities
	  - Start a session-locked profile when a player joins; release it when they leave.
	  - Fail closed: if the profile cannot be loaded (or is from a newer game version) the
	    player is kicked and no service will hand out data for them.
	  - Mark a player as ready with the Player attribute "DataLoaded" = true.
	  - Expose the profile data to OTHER SERVER SERVICES via GetData(). Never expose this
	    to clients, and never mutate Klunks or Items from outside CurrencyService /
	    InventoryService.

	Saving: ProfileStore auto-saves periodically and saves on EndSession. On server shutdown
	it ends all sessions itself (see "Shutdown Handling" in its API docs), so no manual
	BindToClose is needed here.

	ProfileStore must be installed at src/server/Packages/ProfileStore.luau
	(becomes ServerScriptService.Server.Packages.ProfileStore).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local EconomyConfig = require(ReplicatedStorage.Shared.Config.EconomyConfig)
local Types = require(ReplicatedStorage.Shared.Types)
local Signal = require(ReplicatedStorage.Shared.Util.Signal)

-- The library is third-party and not shipped with this project, so check before requiring.
-- Use a direct path so static type checkers can resolve this ModuleScript.
local packagesFolder = script.Parent.Parent:FindFirstChild("Packages")
if packagesFolder == nil then
	error(
		"[DataService] ProfileStore ModuleScript not found. "
			.. "Place it at src/server/Packages/ProfileStore.luau "
			.. "(ServerScriptService.Server.Packages.ProfileStore). See README."
	)
end
local profileStoreModule = packagesFolder:FindFirstChild("ProfileStore")
if profileStoreModule == nil or not profileStoreModule:IsA("ModuleScript") then
	error(
		"[DataService] ProfileStore ModuleScript not found. "
			.. "Place it at src/server/Packages/ProfileStore.luau "
			.. "(ServerScriptService.Server.Packages.ProfileStore). See README."
	)
end
local ProfileStore: any = require(script.Parent.Parent.Packages.ProfileStore)

local KICK_LOAD_FAILED = "Your data could not be loaded. Please rejoin."
local KICK_DATA_INVALID = "Your data could not be verified. Please rejoin."
local KICK_SESSION_ENDED = "Your data session ended. Please rejoin."

-- Profile.Data for brand-new players; Reconcile() fills missing keys of existing profiles.
-- Keep it minimal: only fields that a shipped system actually uses.
local TEMPLATE: Types.ProfileData = {
	Version = GameConfig.Data.ProfileVersion,
	Klunks = EconomyConfig.StartingBalance, -- new players only (existing balances are kept)
	Items = {},
	-- Carried items survive leaving the game (CarryService).
	Carry = {},
	-- The personal machine (MachineService). Upgrade values are level indexes (1 = default).
	Machine = {
		Output = {},
		Extra = {},
		Upgrades = { Speed = 1, Storage = 1, Level = 1 },
		BoostUntil = 0,
		InstantCredits = 0,
		SkipSeconds = 0,
		ResultSeq = 0,
	},
	-- Functional items placed in the world (PlacementService), restored at the plot on rejoin.
	Deployed = {},
	-- Colors of painted items: uid -> "rrggbb" (PaintService).
	Paints = {},
	-- Stage 3: permanent player upgrades (level per upgrade id), level/XP, economy log.
	PlayerUpgrades = {},
	Progress = { Level = 1, XP = 0, Discovered = {} },
	Economy = { Transactions = {}, Requests = {} },
	-- Stage 4: the personal base (BaseService); its chest contents are Items above.
	Base = { Level = 1, ChestLevel = 1, Buildings = {} },
	-- Monetization / cosmetics: unlocks (never inventory items), passes granted, ability cooldowns.
	Cosmetics = { Owned = {}, Equipped = {} },
	Entitlements = {},
	Cooldowns = {},
	-- Processed Robux receipt ids (MonetizationService idempotency).
	Purchases = {},
	Stats = {
		TotalKlunksEarned = 0,
	},
	Settings = {},
	Racing = { BestMs = 0, Races = 0, Wins = 0 },
	Daily = {},
	Achievements = { Done = {}, Stats = {} },
	Onboarding = { Step = 1, Progress = 0, Done = false },
}

-- MIGRATIONS[n] upgrades data from version n to n + 1 (mutating it in place).
-- Reconcile() fills new template keys afterwards, so additive changes need no code here.
local MIGRATIONS: { [number]: (data: any) -> () } = {
	[1] = function(_data: any)
		-- 1 -> 2: Carry, Machine and Purchases were added; Reconcile() creates them.
	end,
	[2] = function(_data: any)
		-- 2 -> 3: Deployed was added; Reconcile() creates it.
	end,
	[3] = function(_data: any)
		-- 3 -> 4: PlayerUpgrades, Progress, Economy were added; Reconcile() creates them.
		-- Existing Klunks and Items (base storage) keep their format.
	end,
	[4] = function(data: any)
		-- 4 -> 5: the base storage became the base chest (BaseService). A bought "Base Storage"
		-- player upgrade (30/60/100/160/250 slots) carries over as a chest level so nobody loses
		-- space they paid for. Items above the new capacity are kept (only new deposits wait).
		local storage = if type(data.PlayerUpgrades) == "table" then data.PlayerUpgrades.StorageCapacity else nil
		local chestLevel = ({ 1, 3, 4, 5, 5 } :: { number })[if type(storage) == "number" then math.clamp(math.floor(storage), 1, 5) else 1]
		if type(data.Base) ~= "table" then
			data.Base = { Level = 1, ChestLevel = chestLevel, Buildings = {} }
		end
	end,
	[5] = function(_data: any)
		-- 5 -> 6: Cosmetics, Entitlements and Cooldowns were added; Reconcile() creates them.
	end,
	[6] = function(_data: any)
		-- 6 -> 7: Racing and Machine.SkipSeconds were added; Reconcile() creates them.
	end,
	[7] = function(data: any)
		-- 7 -> 8: the tutorial. Whoever already discovered an item knows the game: no tutorial.
		local discovered = if type(data.Progress) == "table" then data.Progress.Discovered else nil
		local played = type(discovered) == "table" and next(discovered) ~= nil
		data.Onboarding = { Step = 1, Progress = 0, Done = played }
	end,
	[8] = function(_data: any)
		-- 8 -> 9: Daily was added; Reconcile() creates it.
	end,
}

local DataService = {}

-- Fires (player) once the player's data is loaded and validated.
DataService.PlayerLoaded = Signal.new()

local store: any = nil
local started = false

local Profiles: { [Player]: any } = {} -- every started session (so it can always be ended)
local Ready: { [Player]: boolean } = {} -- validated and safe for other services to use
local Loading: { [Player]: boolean } = {}

-- Returns false when the data must not be used.
local function prepareData(player: Player, profile: any): boolean
	local data = profile.Data
	local version = data.Version

	if type(version) ~= "number" then
		warn(`[DataService] {player.Name}: profile has no valid Version`)
		return false
	end
	if version > GameConfig.Data.ProfileVersion then
		-- Saved by a newer server build: touching it could destroy data we do not understand.
		warn(`[DataService] {player.Name}: profile version {version} is newer than {GameConfig.Data.ProfileVersion}`)
		return false
	end
	while version < GameConfig.Data.ProfileVersion do
		local migrate = MIGRATIONS[version]
		if migrate == nil then
			warn(`[DataService] {player.Name}: no migration from version {version}`)
			return false
		end
		migrate(data)
		version += 1
		data.Version = version
	end

	profile:Reconcile()
	return true
end

local function loadProfile(player: Player)
	local key = GameConfig.Data.KeyPrefix .. tostring(player.UserId)

	local profile: any = nil
	if GameConfig.Debug.SimulateLoadFailure and RunService:IsStudio() then
		warn("[DataService] SimulateLoadFailure is on: skipping StartSessionAsync")
	else
		profile = store:StartSessionAsync(key, {
			-- Stop retrying as soon as the player has left.
			Cancel = function()
				return player.Parent ~= Players
			end,
		})
	end

	if profile == nil then
		-- nil = load failed or was cancelled. Only kick if the player is still here.
		if player.Parent == Players then
			player:Kick(KICK_LOAD_FAILED)
		end
		return
	end

	profile:AddUserId(player.UserId) -- lets Roblox erasure requests find this key (GDPR)

	if player.Parent ~= Players then
		-- Left while loading: release immediately so the lock is not held for nothing.
		profile:EndSession()
		return
	end

	profile.OnSessionEnd:Connect(function()
		-- Fires on EndSession, on a session steal by another server, and on shutdown.
		if Profiles[player] == profile then
			Profiles[player] = nil
			Ready[player] = nil
		end
		if player.Parent == Players then
			player:Kick(KICK_SESSION_ENDED)
		end
	end)
	Profiles[player] = profile

	if not prepareData(player, profile) then
		player:Kick(KICK_DATA_INVALID)
		profile:EndSession()
		return
	end

	Ready[player] = true
	DataService.PlayerLoaded:Fire(player) -- services restore carried items, machine, plot
	player:SetAttribute("DataLoaded", true)
end

local function onPlayerAdded(player: Player)
	if Loading[player] or Profiles[player] ~= nil then
		return
	end
	if ProfileStore.IsClosing then
		player:Kick(KICK_LOAD_FAILED)
		return
	end

	Loading[player] = true
	local ok, err = xpcall(loadProfile, debug.traceback, player)
	Loading[player] = nil

	if not ok then
		warn(`[DataService] unexpected error while loading {player.Name}: {tostring(err)}`)
		-- Fail closed: never leave a player in the game without verified data.
		local profile = Profiles[player]
		Profiles[player] = nil
		Ready[player] = nil
		if profile ~= nil then
			profile:EndSession()
		end
		if player.Parent == Players then
			player:Kick(KICK_LOAD_FAILED)
		end
	end
end

local beforeRelease: { (player: Player) -> () } = {}

local function onPlayerRemoving(player: Player)
	-- Let other services write last changes (e.g. a reward still in the machine) while the data
	-- is still loaded. Runs synchronously, so it always happens before EndSession below.
	if Ready[player] then
		for _, callback in beforeRelease do
			local ok, err = xpcall(callback, debug.traceback, player)
			if not ok then
				warn(`[DataService] before-release callback failed for {player.Name}: {tostring(err)}`)
			end
		end
	end

	local profile = Profiles[player]
	Profiles[player] = nil
	Ready[player] = nil
	Loading[player] = nil
	if profile ~= nil then
		profile:EndSession() -- final save + releases the session lock
	end
end

-- Studio helper: tells you immediately whether DataStores are reachable.
local function reportDataStoreState()
	local deadline = os.clock() + 10
	while ProfileStore.DataStoreState == "NotReady" and os.clock() < deadline do
		task.wait(0.25)
	end
	print(`[DataService] DataStoreState = {tostring(ProfileStore.DataStoreState)}`)
	if ProfileStore.DataStoreState ~= "Access" then
		warn(
			"[DataService] DataStores are not writable here. In Studio, publish the place and enable "
				.. "Game Settings > Security > Enable Studio Access to API Services, or use Debug.UseMockStore."
		)
	end
end

DataService.MigrationsForTest = MIGRATIONS

function DataService.Start()
	assert(not started, "[DataService] Start() called twice")
	started = true

	local baseStore = ProfileStore.New(GameConfig.Data.StoreName, TEMPLATE)
	-- DevTests reset balances, chests and machines, so they must never touch a real profile.
	local devTests = RunService:IsStudio()
		and (GameConfig.Debug.EnableDevTests or game:GetService("ServerScriptService"):GetAttribute("RunDevTests") == true)
	-- ServerScriptService attribute TestStore = true (Studio only): play around without saving.
	local testStore = RunService:IsStudio() and game:GetService("ServerScriptService"):GetAttribute("TestStore") == true
	if (GameConfig.Debug.UseMockStore or devTests or testStore) and RunService:IsStudio() then
		warn("[DataService] Mock store (Debug.UseMockStore or DevTests): data is NOT saved to the DataStore")
		store = baseStore.Mock
	else
		store = baseStore
	end

	ProfileStore.OnError:Connect(function(message: string, storeName: string, profileKey: string)
		warn(`[DataService] ProfileStore error ({storeName}/{profileKey}): {message}`)
	end)
	ProfileStore.OnCriticalToggle:Connect(function(isCritical: boolean)
		if isCritical then
			warn("[DataService] DataStore is in a critical state: saves are failing repeatedly")
		else
			print("[DataService] DataStore recovered from critical state")
		end
	end)

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	-- Players that joined before this script ran.
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	task.spawn(reportDataStoreState)
end

-- Registers a callback that runs when a loaded player leaves, BEFORE their profile is saved
-- and released. The callback must not yield. Use it for last-moment data writes.
function DataService.OnBeforeRelease(callback: (player: Player) -> ())
	table.insert(beforeRelease, callback)
end

function DataService.IsLoaded(player: Player): boolean
	local profile = Profiles[player]
	return Ready[player] == true and profile ~= nil and profile:IsActive()
end

-- For OTHER SERVER SERVICES only. Returns nil unless the data is loaded and active.
function DataService.GetData(player: Player): Types.ProfileData?
	if not DataService.IsLoaded(player) then
		return nil
	end
	local profile = Profiles[player]
	return profile.Data :: any
end

-- Starts a save now instead of waiting for the next auto save (does not yield).
function DataService.SaveNow(player: Player)
	if DataService.IsLoaded(player) then
		Profiles[player]:Save()
	end
end

-- Saves and waits until a FINISHED save contains the change (isSaved looks at the saved data).
-- Yields up to `timeout` seconds. false = not confirmed: assume it is not on disk yet. Keeps
-- working when the player leaves meanwhile (the leave save confirms it as well).
function DataService.SaveAndConfirm(player: Player, isSaved: (saved: any) -> boolean, timeout: number): boolean
	local profile = Profiles[player]
	if profile == nil or not DataService.IsLoaded(player) then
		return false
	end
	local confirmed = false
	local connection = profile.OnAfterSave:Connect(function(saved: any)
		if type(saved) == "table" and isSaved(saved) then
			confirmed = true
		end
	end)
	profile:Save()
	local deadline = os.clock() + timeout
	while not confirmed and os.clock() < deadline do
		task.wait(0.1)
	end
	connection:Disconnect()
	return confirmed
end

-- Polls until the player's data is ready, the player leaves, or the timeout passes.
function DataService.WaitForData(player: Player, timeout: number): Types.ProfileData?
	local deadline = os.clock() + timeout
	while player.Parent == Players and os.clock() < deadline do
		local data = DataService.GetData(player)
		if data ~= nil then
			return data
		end
		task.wait(0.1)
	end
	return DataService.GetData(player)
end

return DataService
