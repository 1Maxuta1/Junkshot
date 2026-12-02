--!strict
--[[
	SpawnService: players never appear on top of each other.

	Roblox picks a random enabled SpawnLocation without looking whether someone is already
	standing there. Right after a character appears on one of the pads in Workspace.Map.Spawns,
	this moves it to a FREE pad: no other character within CLEAR studs and not just handed to
	somebody else (two players spawning in the same moment get different pads). When every pad
	is taken, it picks the emptiest one and a random spot on it, away from its centre.

	Pads at the same place (duplicates) count once. Characters that appear anywhere else (a
	future base respawn, a race) are left alone.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local SpawnService = {}

local CLEAR = 6 -- studs around a pad that must be free of other characters
local NEAR_PAD = 12 -- a character this close to a pad's centre counts as "spawned there"
local HOLD = 3 -- seconds a pad stays reserved for the player it was given to
local STAND = 3 -- studs from the top of the pad to the HumanoidRootPart

local started = false
local reserved: { [BasePart]: number } = {}

-- Enabled pads in Map.Spawns, one per place (copies at the same position are skipped).
local function pads(): { BasePart }
	local map = Workspace:FindFirstChild("Map")
	local folder = if map ~= nil then map:FindFirstChild("Spawns") else nil
	local list: { BasePart } = {}
	local seen: { [string]: boolean } = {}
	if folder == nil then
		return list
	end
	for _, pad in folder:GetDescendants() do
		if pad:IsA("SpawnLocation") and pad.Enabled then
			local p = pad.Position
			local key = `{math.floor(p.X + 0.5)}:{math.floor(p.Y + 0.5)}:{math.floor(p.Z + 0.5)}`
			if not seen[key] then
				seen[key] = true
				table.insert(list, pad)
			end
		end
	end
	return list
end

-- Distance from a pad to the nearest other living character.
local function nearestOther(pad: BasePart, except: Model): number
	local nearest = math.huge
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character ~= nil and character ~= except then
			local root = character:FindFirstChild("HumanoidRootPart")
			if root ~= nil and root:IsA("BasePart") then
				local offset = root.Position - pad.Position
				nearest = math.min(nearest, Vector3.new(offset.X, 0, offset.Z).Magnitude)
			end
		end
	end
	return nearest
end

local function place(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return
	end
	local list = pads()
	if #list == 0 then
		return
	end
	-- Only characters that Roblox just put on one of our pads.
	local onPad = false
	for _, pad in list do
		local offset = root.Position - pad.Position
		if Vector3.new(offset.X, 0, offset.Z).Magnitude <= NEAR_PAD and math.abs(offset.Y) <= NEAR_PAD then
			onPad = true
			break
		end
	end
	if not onPad then
		return
	end

	local now = os.clock()
	local free: { BasePart } = {}
	local best: BasePart? = nil
	local bestDistance = -1
	for _, pad in list do
		local distance = nearestOther(pad, character)
		if (reserved[pad] or 0) > now then
			distance = 0 -- just given to someone who may not be standing on it yet
		end
		if distance >= CLEAR then
			table.insert(free, pad)
		end
		if distance > bestDistance then
			best, bestDistance = pad, distance
		end
	end

	local pad: BasePart
	local offset = Vector3.zero
	if #free > 0 then
		pad = free[math.random(#free)]
	else
		pad = best :: BasePart -- every pad is taken: the emptiest one, off its centre
		local angle = math.random() * math.pi * 2
		local radius = math.min(pad.Size.X, pad.Size.Z) * 0.4
		offset = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
	end
	reserved[pad] = now + HOLD

	local top = pad.CFrame * CFrame.new(offset.X, pad.Size.Y / 2 + STAND, offset.Z)
	local _, yaw, _ = pad.CFrame:ToOrientation()
	character:PivotTo(CFrame.new(top.Position) * CFrame.Angles(0, yaw, 0))
end

function SpawnService.Start()
	assert(not started, "[SpawnService] Start() called twice")
	started = true
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character: Model)
			if character:WaitForChild("HumanoidRootPart", 5) == nil then
				return
			end
			task.defer(place, character) -- after Roblox has put it on its spawn pad
		end)
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
end

return SpawnService
