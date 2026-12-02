--!strict
--[[
	RaceController: what a player sees of the race (server: RaceService). Display only.

	  Open       "Race in 1:32 ..." for everyone
	  Countdown  3 - 2 - 1 - GO!, the start lights on the arch turn on one by one
	  Racing     lap, place and time for racers, plus an arrow over the next checkpoint
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local RaceConfig = require(game:GetService("ReplicatedStorage").Shared.Config.RaceConfig)

local Theme = require(script.Parent.UI.Theme)
local NotifyController = require(script.Parent.NotifyController)
local UpgradeReveal = require(script.Parent.UI.UpgradeReveal)
local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)
local GameConfig = require(game:GetService("ReplicatedStorage").Shared.Config.GameConfig)
local JunkFactory = require(game:GetService("ReplicatedStorage").Shared.Util.JunkFactory)

local RaceController = {}

local localPlayer = Players.LocalPlayer
local LIGHT_OFF = Color3.fromRGB(90, 30, 34)
local LIGHT_RED = Color3.fromRGB(255, 60, 50)
local LIGHT_GREEN = Color3.fromRGB(70, 230, 110)

local function clock(seconds: number): string
	local left = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", left // 60, left % 60)
end

local function setLights(count: number, color: Color3)
	for _, lamp in CollectionService:GetTagged("RaceStartLight") do
		if lamp:IsA("BasePart") then
			local on = (lamp:GetAttribute("Order") or 0) <= count
			lamp.Color = if on then color else LIGHT_OFF
			lamp.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
end

-- The big plaza board: page 1 the countdown, a click shows prizes / your record for a while.
local PAGE_SECONDS = 8
local boardPage, boardPageUntil = 1, 0
local hooked: { [Instance]: boolean } = {}

local function formatMs(ms: any): string
	return if type(ms) == "number" and ms > 0 then string.format("%d:%05.2f", ms // 60000, ms % 60000 / 1000) else "no time yet"
end

local function boardTexts(): (string, string, string)
	if os.clock() > boardPageUntil then
		boardPage = 1
	end
	if boardPage == 2 then
		local p = RaceConfig.Prizes
		return "PRIZES", `1st {p[1]}   2nd {p[2]}   3rd {p[3]}`, `{RaceConfig.MinForPrizes}+ racers. Alone: {RaceConfig.SoloReward}. New record: +{RaceConfig.RecordBonus}`
	elseif boardPage == 3 then
		return "YOUR BEST TIME", formatMs(localPlayer:GetAttribute("RaceBestMs")), `{RaceConfig.Laps} laps. Any vehicle can win`
	end
	local state = Workspace:GetAttribute("RaceState")
	local startsAt = Workspace:GetAttribute("RaceStartsAt")
	local left = if type(startsAt) == "number" then startsAt - Workspace:GetServerTimeNow() else 0
	if state == "Open" then
		return "JOIN NOW!", clock(left), `{Workspace:GetAttribute("RaceRacers") or 0} / {RaceConfig.MaxRacers} racers. Go to the Raceway`
	elseif state == "Countdown" or state == "Racing" then
		return "LIVE", "RACE!", "Watch it at the Raceway"
	end
	return "NEXT RACE", clock(left), "Bring your own vehicle. Tap the board"
end

-- The countdown on the signs at the raceway: under the gate sign and on the records board.
local function updateRaceway()
	local map = Workspace:FindFirstChild("Map")
	local zone = if map ~= nil then map:FindFirstChild("RaceZone") else nil
	if zone == nil then
		return
	end
	local state = Workspace:GetAttribute("RaceState")
	local startsAt = Workspace:GetAttribute("RaceStartsAt")
	local left = if type(startsAt) == "number" then startsAt - Workspace:GetServerTimeNow() else 0
	local text = if state == "Open" then `JOIN NOW!  ·  {clock(left)}`
		elseif state == "Countdown" or state == "Racing" then "LIVE  ·  RACE!"
		else `NEXT RACE  ·  {clock(left)}`
	local entrance = zone:FindFirstChild("Entrance")
	if entrance ~= nil then
		for _, label in entrance:GetDescendants() do
			if label:IsA("TextLabel") and label.Name == "Subtitle" then
				label.Text = text
			end
		end
	end
	for _, face in CollectionService:GetTagged("RaceBoard") do
		for _, records in face:GetDescendants() do
			local gui = records.Parent
			if records:IsA("TextLabel") and records.Name == "Subtitle" and gui ~= nil then
				records.Size = UDim2.fromScale(0.92, 0.5) -- room for the countdown below the times
				local timer = gui:FindFirstChild("Timer")
				if timer == nil then
					local label = Instance.new("TextLabel")
					label.Name = "Timer"
					label.Position = UDim2.fromScale(0.04, 0.82)
					label.Size = UDim2.fromScale(0.92, 0.15)
					label.BackgroundTransparency = 1
					label.Font = Enum.Font.FredokaOne
					label.TextColor3 = Color3.fromRGB(255, 210, 60)
					label.TextScaled = true
					label.Parent = gui
					timer = label
				end
				(timer :: TextLabel).Text = text
			end
		end
	end
end

-- The finish screen in the style of purchases and upgrades: a trophy of your place, the prize.
local PLACE_COLORS = { Color3.fromRGB(255, 200, 50), Color3.fromRGB(205, 215, 232), Color3.fromRGB(214, 130, 70) }
local function ordinal(place: number): string
	return if place == 1 then "1ST" elseif place == 2 then "2ND" elseif place == 3 then "3RD" else `{place}TH`
end
local function showResult(result: any)
	local place = result.Place :: number
	local color = PLACE_COLORS[place] or Color3.fromRGB(110, 180, 255)
	local model = JunkFactory.Build(if place <= 3 then "golden_trophy" else "dented_trophy", "World")
	if model == nil then
		return
	end
	if place == 2 or place == 3 then -- silver and bronze cups: re-tint the gold
		for _, piece in model:GetDescendants() do
			if piece:IsA("BasePart") then
				local h, s, v = piece.Color:ToHSV()
				if h > 0.08 and h < 0.17 and s > 0.4 then
					local th, ts = color:ToHSV()
					piece.Color = Color3.fromHSV(th, if place == 2 then 0.08 else ts, v)
				end
			end
		end
	end
	local seconds = (result.TimeMs or 0) / 1000
	UpgradeReveal.Sparks(localPlayer, color)
	UpgradeReveal.Show({
		Model = model,
		Head = `{ordinal(place)} PLACE!`,
		Name = `+{result.Prize} {GameConfig.Klunks.Symbol}`,
		Detail = string.format("%d:%05.2f  ·  %d racers", seconds // 60, seconds % 60, result.Racers or 1)
			.. (if result.Best then "  ·  NEW PERSONAL BEST!" else ""),
		Color = color,
		Seconds = 6,
	})
end

local updateBoards: () -> ()
function updateBoards()
	local title, main, note = boardTexts()
	for _, board in CollectionService:GetTagged("RaceTimerBoard") do
		if not hooked[board] then
			local click = board:FindFirstChildOfClass("ClickDetector")
			if click ~= nil then
				hooked[board] = true
				click.MouseClick:Connect(function()
					boardPage = boardPage % 3 + 1
					boardPageUntil = os.clock() + PAGE_SECONDS
					updateBoards()
				end)
			end
		end
		for _, gui in board:GetChildren() do
			if gui:IsA("SurfaceGui") then
				for name, text in { Title = title, Main = main, Note = note } do
					local label = gui:FindFirstChild(name)
					if label ~= nil and label:IsA("TextLabel") then
						label.Text = text
					end
				end
			end
		end
	end
end

local function mount()
	local gui = Instance.new("ScreenGui")
	gui.Name = "JunkshotRace"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets -- the bar sits at the very top
	gui.DisplayOrder = 5

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 12) -- level with the money pill
	bar.Size = UDim2.new(0.44, 0, 0, 26)
	bar.BackgroundColor3 = Theme.Colors.Ink
	bar.BackgroundTransparency = 0.15
	bar.Visible = false
	Theme.Corner(bar, UDim.new(0, 12))
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(400, 28)
	limit.Parent = bar
	bar.Parent = gui
	local label = Theme.Label({
		Name = "Text",
		Text = "",
		Size = UDim2.new(1, -16, 0.8, 0),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Color = Theme.Colors.White,
		MinTextSize = 10,
		MaxTextSize = 20,
		Parent = bar,
	})
	local big = Theme.Label({
		Name = "Countdown",
		Text = "",
		Size = UDim2.fromScale(0.4, 0.26),
		Position = UDim2.fromScale(0.5, 0.36),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Color = Theme.Colors.Sun,
		MinTextSize = 30,
		MaxTextSize = 120,
		Parent = gui,
	})
	Theme.TextStroke(big, Theme.Colors.Ink, 4)

	local arrow = Instance.new("BillboardGui")
	arrow.Name = "NextCheckpoint"
	arrow.Size = UDim2.fromOffset(60, 60)
	arrow.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
	arrow.AlwaysOnTop = true
	arrow.LightInfluence = 0
	arrow.Enabled = false
	arrow.ResetOnSpawn = false
	local arrowLabel = Theme.Label({
		Name = "Arrow",
		Text = "▼",
		Size = UDim2.fromScale(1, 1),
		Color = Theme.Colors.Sun,
		MinTextSize = 20,
		MaxTextSize = 60,
		Parent = arrow,
	})
	Theme.TextStroke(arrowLabel, Theme.Colors.Ink, 3)
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	arrow.Parent = playerGui
	gui.Parent = playerGui

	local function showArrow()
		local nextIndex = localPlayer:GetAttribute("RaceNext")
		arrow.Enabled = false
		if type(nextIndex) ~= "number" then
			return
		end
		for _, part in CollectionService:GetTagged("RaceCheckpoint") do
			if part:GetAttribute("Index") == nextIndex then
				arrow.Adornee = part
				arrow.Enabled = true
			end
		end
	end
	localPlayer:GetAttributeChangedSignal("RaceNext"):Connect(showArrow)

	local lastBoard = 0
	while true do
		if os.clock() - lastBoard >= 1 then
			lastBoard = os.clock()
			updateBoards()
			updateRaceway()
		end
		local state = Workspace:GetAttribute("RaceState")
		local now = Workspace:GetServerTimeNow()
		local racing = type(localPlayer:GetAttribute("RaceLap")) == "number"
		local goAt = Workspace:GetAttribute("RaceGoAt")
		local startsAt = Workspace:GetAttribute("RaceStartsAt")
		big.Text = ""
		if state == "Open" and type(startsAt) == "number" then
			bar.Visible = true
			local you = if localPlayer:GetAttribute("RaceJoined") == true then "you are in!" else "join at the Raceway"
			label.Text = `🏁 Race in {clock(startsAt - now)}  ·  {Workspace:GetAttribute("RaceRacers") or 0}/8  ·  {you}`
		elseif (state == "Countdown" or state == "Racing") and type(goAt) == "number" then
			local left = goAt - now
			bar.Visible = racing
			if state == "Countdown" and left > 0 then
				setLights(math.clamp(4 - math.ceil(left), 0, 3), LIGHT_RED)
				if racing then
					label.Text = "Get ready!"
					big.Text = if left <= 3 then tostring(math.ceil(left)) else ""
				end
			else
				setLights(3, LIGHT_GREEN)
				if racing then
					big.Text = if left > -1 then "GO!" else ""
					local laps = Workspace:GetAttribute("RaceLaps") or 1
					label.Text = string.format("LAP %d/%d  ·  PLACE %d  ·  %.1f s", localPlayer:GetAttribute("RaceLap") :: number,
						laps, localPlayer:GetAttribute("RacePlace") or 1, math.max(0, -left))
				end
			end
		else
			bar.Visible = state == "Results" and racing
			if bar.Visible then
				label.Text = `🏁 You finished in place {localPlayer:GetAttribute("RacePlace") or "-"}`
			end
			setLights(0, LIGHT_OFF)
		end
		NotifyController.Reserve(if bar.Visible then 32 else 0)
		task.wait(0.1)
	end
end

function RaceController.Start()
	Remotes.GetEvent("RaceFx").OnClientEvent:Connect(function(result: any)
		if type(result) == "table" and type(result.Place) == "number" then
			showResult(result)
		end
	end)
	task.spawn(mount)
end

return RaceController
