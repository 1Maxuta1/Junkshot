--!strict
--[[
	ThrowService: validates and performs throws of carried junk.

	Flow
	  1. Client fires ThrowRequest(uid, aimTarget). RemoteGuard checks rate limit and types.
	  2. TryThrow validates: cooldown, living character, the player really carries `uid`.
	  3. The server builds the throw itself: origin from the SERVER's character position,
	     velocity from Ballistics.Solve (fixed angle, range and speed clamped by config).
	     The client never sends a velocity or an origin.
	  4. The arc is raycast once (Ballistics.Simulate) to find the landing point. No engine
	     physics is involved, so nothing can be pushed, flung or duplicated.
	     Inside an Aurora Reactor's aura the same arc is flown slower (Ballistics.SlowPoints):
	     only the flight time changes, the landing point does not.
	  5. Lifecycle, in this order and without yielding:
	       carry list --TakeByUid--> record --JunkService.SpawnAt--> ONE world object
	     The world object is created at once at its FINAL pivot and stays locked (no prompt,
	     cannot be claimed) for the flight time. Just before it is parented, ThrowFx goes to
	     nearby clients, so they receive the event first and then move that same object along
	     the arc locally. No second object ever exists, on the server or on any client.
	  6. When the flight time is over the lock expires and it is ordinary dropped junk again
	     (any player can pick it up; it expires if nobody does).
	  If no landing spot exists at all, the record goes back into the thrower's carry list.

	Public API (server only)
	  TryThrow(player, uid, aimTarget) -> (ok, errorCode?)
	  IsInFlight(uid) -> boolean
	  Landed  Signal (thrower: Player, record: CarriedJunk, position: Vector3, hit: Instance?)
	          Fired when the flight time is over. Future systems can react to `hit`.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local Ballistics = require(ReplicatedStorage.Shared.Util.Ballistics)
local Signal = require(ReplicatedStorage.Shared.Util.Signal)
local Validate = require(ReplicatedStorage.Shared.Util.Validate)
local CarryService = require(script.Parent.CarryService)
local JunkService = require(script.Parent.JunkService)
local RemoteGuard = require(script.Parent.RemoteGuard)
local SlowFieldService = require(script.Parent.SlowFieldService)

local WALL_BACKOFF = 1.5 -- studs a wall hit is moved back before searching the ground below it

local ThrowService = {}

ThrowService.Errors = table.freeze({
	InvalidArguments = "InvalidArguments",
	Cooldown = "Cooldown",
	NoCharacter = "NoCharacter",
	NotCarried = "NotCarried",
	NoLanding = "NoLanding",
})

ThrowService.Landed = Signal.new() -- (thrower: Player, record: CarriedJunk, position: Vector3, hit: Instance?)

local started = false
local fxRemote: RemoteEvent? = nil
local lastThrowAt: { [Player]: number } = {}
local track: (flight: any) -> () -- Knockdown section below
local setRagdoll: (character: Model, on: boolean) -> ()

local function isFiniteVector(value: any): boolean
	return typeof(value) == "Vector3"
		and Validate.IsFiniteNumber(value.X)
		and Validate.IsFiniteNumber(value.Y)
		and Validate.IsFiniteNumber(value.Z)
end

-- Everything the arc should pass through: characters and junk.
local function buildParams(): RaycastParams
	local excluded: { Instance } = {}
	local container = Workspace:FindFirstChild(GameConfig.Junk.ContainerName)
	if container ~= nil then
		table.insert(excluded, container)
	end
	for _, player in Players:GetPlayers() do
		if player.Character ~= nil then
			table.insert(excluded, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excluded
	params.IgnoreWater = true
	params.RespectCanCollide = true -- invisible zones and decorations without collision are ignored
	return params
end

-- Start of the throw: in front of and above the root, unless that point is inside a wall.
local function getOrigin(root: BasePart, params: RaycastParams): Vector3
	local throw = GameConfig.Throw
	local look = root.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	flatLook = if flatLook.Magnitude > 1e-3 then flatLook.Unit else Vector3.zero

	local raised = root.Position + Vector3.new(0, throw.OriginHeight, 0)
	local desired = raised + flatLook * throw.OriginForward
	if Workspace:Raycast(raised, desired - raised, params) ~= nil then
		return raised
	end
	return desired
end

-- Where the junk comes to rest for a given arc hit.
local function resolveLanding(hit: Ballistics.Hit): Vector3
	local normal = hit.Normal
	if normal ~= nil and normal.Y < GameConfig.Junk.MinGroundNormalY then
		-- Hit a wall or a steep side: fall straight down in front of it.
		return hit.Position + Vector3.new(normal.X, 0, normal.Z) * WALL_BACKOFF
	end
	return hit.Position
end

local function sendFx(fx: Types.ThrowFx, thrower: Player)
	local remote = fxRemote
	if remote == nil then
		return
	end
	local range = GameConfig.Throw.FxRange
	for _, player in Players:GetPlayers() do
		local send = player == thrower
		if not send then
			local character = player.Character
			local pivot = if character ~= nil then character:GetPivot().Position else nil
			send = pivot ~= nil
				and (
					(pivot - fx.Origin).Magnitude <= range
					or (pivot - fx.FinalPivot.Position).Magnitude <= range
				)
		end
		if send then
			remote:FireClient(player, fx)
		end
	end
end

function ThrowService.TryThrow(player: Player, uid: any, aimTarget: any): (boolean, string?)
	if not Validate.IsUid(uid) or not isFiniteVector(aimTarget) then
		return false, ThrowService.Errors.InvalidArguments
	end

	local now = os.clock()
	local last = lastThrowAt[player]
	if last ~= nil and now - last < GameConfig.Throw.Cooldown then
		return false, ThrowService.Errors.Cooldown
	end
	lastThrowAt[player] = now

	local root = CarryService.GetLiveRoot(player)
	if root == nil then
		return false, ThrowService.Errors.NoCharacter
	end
	if not CarryService.HasUid(player, uid) then
		return false, ThrowService.Errors.NotCarried
	end

	local params = buildParams()
	local origin = getOrigin(root, params)
	local velocity = Ballistics.Solve(origin, aimTarget, root.CFrame.LookVector)
	local hit = Ballistics.Simulate(origin, velocity, params)
	local landing = resolveLanding(hit)

	-- No yields from the HasUid check to the end, so nobody can interleave.
	local record = CarryService.TakeByUid(player, uid)
	if record == nil then
		return false, ThrowService.Errors.NotCarried
	end

	local slowPoints = Ballistics.SlowPoints(origin, velocity, Ballistics.GetGravity(), hit.Time, SlowFieldService.FactorAt)
	local flightTime = if slowPoints ~= nil then slowPoints[#slowPoints][1] else hit.Time
	local options = {
		Uid = record.Uid,
		Lifetime = GameConfig.Junk.DroppedLifetime,
		LockedFor = flightTime,
		-- Legendary+ and crafted items cannot be picked up by other players.
		ReservedFor = if ItemConfig.IsProtected(record.Id) then player.UserId else nil,
		-- Runs after the object is placed but before it replicates, so clients get the event first.
		BeforeParent = function(model: Model)
			sendFx({
				Uid = record.Uid,
				JunkId = record.Id,
				ThrowerUserId = player.UserId,
				Origin = origin,
				Velocity = velocity,
				Gravity = Ballistics.GetGravity(),
				FlightTime = flightTime,
				SlowPoints = slowPoints,
				FinalPivot = model:GetPivot(),
			}, player)
		end,
	}
	local model = JunkService.SpawnAt(record.Id, landing, options)
	if model == nil then
		-- No ground below the landing point (e.g. over the void): it lands at the thrower's feet.
		model = JunkService.SpawnAt(record.Id, root.Position, options)
	end
	if model == nil then
		-- Nowhere to put it: give it back instead of losing it.
		CarryService.AddJunk(player, record.Id, record.Uid)
		return false, ThrowService.Errors.NoLanding
	end

	track({
		Thrower = player,
		Origin = origin,
		Velocity = velocity,
		SlowPoints = slowPoints,
		Started = os.clock(),
		FlightTime = flightTime,
	})

	local landedAt = model:GetPivot().Position
	local hitInstance = hit.Instance
	task.delay(flightTime, function()
		ThrowService.Landed:Fire(player, record, landedAt, hitInstance)
	end)
	return true, nil
end

---------------------------------------------------------------------------------------------
-- Knockdown: while an item flies, the server follows the same arc and checks the other
-- characters near it. The first one it touches falls down for Knockdown.Duration seconds
-- (nothing is taken from them; the item still lands where it was going to land).
-- Players: their own client does the fall (it owns the character's physics; event Knockdown).
-- NPCs tagged KNOCK_TAG (Studio test dummies): the server does it.
---------------------------------------------------------------------------------------------

local KNOCK_TAG = "KnockdownTarget"

type Flight = {
	Thrower: Player,
	Origin: Vector3,
	Velocity: Vector3,
	SlowPoints: { { number } }?,
	Started: number,
	FlightTime: number,
}

local flights: { Flight } = {}
local flightLoop: RBXScriptConnection? = nil
local immuneUntil: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

local function knockdownOn(player: Player): boolean
	return player:GetAttribute("Knockdown") ~= false
end

-- Living humanoids that a flight from `thrower` may knock down right now.
local function targets(thrower: Player): { Model }
	local list: { Model } = {}
	for _, player in Players:GetPlayers() do
		if player ~= thrower and player.Character ~= nil and knockdownOn(player) then
			table.insert(list, player.Character)
		end
	end
	for _, npc in CollectionService:GetTagged(KNOCK_TAG) do
		if npc:IsA("Model") and npc:IsDescendantOf(Workspace) then
			table.insert(list, npc)
		end
	end
	return list
end

-- Ragdoll: every body joint (not the root joint) is let go, so the character flops over like a
-- rag doll. Done on the server so everyone sees the same thing; `false` puts the joints back.
--   AnimationConstraint rigs (Roblox avatar joints): switch the constraint off; the ball sockets
--     the avatar already has keep the limbs attached.
--   Motor6D rigs (older characters, built NPCs): add a ball socket and switch the motor off.
local RAGDOLL = "Ragdoll"

function setRagdoll(character: Model, on: boolean)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if on and humanoid ~= nil and humanoid.RequiresNeck then
		humanoid:SetAttribute("RagdollNeck", true) -- a loose neck must not kill
		humanoid.RequiresNeck = false
	end
	for _, joint in character:GetDescendants() do
		if joint.Name == "Root" or joint.Name == "RootJoint" then
			continue
		end
		if joint:IsA("AnimationConstraint") then
			joint.Enabled = not on
		elseif joint:IsA("Motor6D") and joint.Part0 ~= nil and joint.Part1 ~= nil then
			local name = RAGDOLL .. joint.Name
			local existing = (joint.Parent :: Instance):FindFirstChild(name)
			if on and existing == nil then
				local a0 = Instance.new("Attachment")
				a0.Name = name .. "0"
				a0.CFrame = joint.C0
				a0.Parent = joint.Part0
				local a1 = Instance.new("Attachment")
				a1.Name = name .. "1"
				a1.CFrame = joint.C1
				a1.Parent = joint.Part1
				local socket = Instance.new("BallSocketConstraint")
				socket.Name = name
				socket.Attachment0 = a0
				socket.Attachment1 = a1
				socket.LimitsEnabled = true
				socket.UpperAngle = 75
				socket.TwistLimitsEnabled = true
				socket.TwistLowerAngle = -50
				socket.TwistUpperAngle = 50
				socket.Parent = joint.Parent
				joint.Enabled = false
			elseif not on and existing ~= nil then
				existing:Destroy()
				for suffix, part in { ["0"] = joint.Part0, ["1"] = joint.Part1 } do
					local attachment = (part :: BasePart):FindFirstChild(name .. suffix)
					if attachment ~= nil then
						attachment:Destroy()
					end
				end
				joint.Enabled = true
			end
		end
	end
	-- Limbs collide while loose (otherwise they sink into the ground); back to normal after.
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			if on then
				part:SetAttribute("RagdollCollide", part.CanCollide)
				part.CanCollide = true
			elseif part:GetAttribute("RagdollCollide") ~= nil then
				part.CanCollide = part:GetAttribute("RagdollCollide") == true
				part:SetAttribute("RagdollCollide", nil)
			end
		end
	end
	if not on and humanoid ~= nil and humanoid:GetAttribute("RagdollNeck") then
		humanoid:SetAttribute("RagdollNeck", nil)
		humanoid.RequiresNeck = true
	end
end

local function knock(character: Model, direction: Vector3): boolean
	local config = GameConfig.Throw.Knockdown
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or root == nil or not root:IsA("BasePart") or humanoid.Health <= 0 or humanoid.Sit then
		return false
	end
	local now = os.clock()
	if (immuneUntil[character] or 0) > now then
		return false
	end
	immuneUntil[character] = now + config.Duration + config.Immunity
	setRagdoll(character, true)
	-- Every client hears the oof; the victim's own client also does the fall (it owns the physics).
	Remotes.GetEvent("Knockdown"):FireAllClients(character, direction)
	local player = Players:GetPlayerFromCharacter(character)
	if player == nil then
		-- A server NPC: the server owns its physics.
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		root.AssemblyLinearVelocity = direction * config.Push + Vector3.new(0, config.Lift, 0)
	end
	task.delay(config.Duration, function()
		if character.Parent == nil then
			return
		end
		setRagdoll(character, false)
		if player == nil and humanoid.Health > 0 then
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
	return true
end

local function stepFlights()
	local config = GameConfig.Throw.Knockdown
	local gravity = Ballistics.GetGravity()
	local now = os.clock()
	for index = #flights, 1, -1 do
		local flight = flights[index]
		local elapsed = now - flight.Started
		local done = elapsed >= flight.FlightTime or flight.Thrower.Parent ~= Players or not knockdownOn(flight.Thrower)
		if not done then
			local arcTime = if flight.SlowPoints ~= nil then Ballistics.ArcTime(flight.SlowPoints, elapsed) else elapsed
			local position = Ballistics.PositionAt(flight.Origin, flight.Velocity, gravity, arcTime)
			for _, character in targets(flight.Thrower) do
				local root = character:FindFirstChild("HumanoidRootPart")
				if root ~= nil and root:IsA("BasePart") then
					local offset = position - root.Position
					local sideways = Vector3.new(offset.X, 0, offset.Z)
					if sideways.Magnitude <= config.HitRadius and math.abs(offset.Y) <= config.HitHeight then
						local push = Vector3.new(flight.Velocity.X, 0, flight.Velocity.Z)
						if knock(character, if push.Magnitude > 1e-3 then push.Unit else Vector3.zAxis) then
							done = true -- one item knocks down one character
							break
						end
					end
				end
			end
		end
		if done then
			table.remove(flights, index)
		end
	end
	if #flights == 0 and flightLoop ~= nil then
		flightLoop:Disconnect()
		flightLoop = nil
	end
end

function track(flight: Flight)
	if not knockdownOn(flight.Thrower) then
		return
	end
	table.insert(flights, flight)
	if flightLoop == nil then
		flightLoop = RunService.Heartbeat:Connect(stepFlights)
	end
end

-- True while the thrown object exists but is still locked (flying).
function ThrowService.IsInFlight(uid: string): boolean
	local model = JunkService.GetByUid(uid)
	return model ~= nil and not JunkService.IsClaimable(model)
end

function ThrowService.Start()
	assert(not started, "[ThrowService] Start() called twice")
	started = true

	fxRemote = Remotes.GetEvent("ThrowFx")

	RemoteGuard.ConnectEvent(Remotes.GetEvent("ThrowRequest"), {
		Name = "ThrowRequest",
		MaxArgs = 2,
		RateLimit = GameConfig.RateLimits.ThrowRequest,
		Validate = function(uid: any, aimTarget: any): boolean
			return Validate.IsUid(uid) and isFiniteVector(aimTarget)
		end,
	}, function(player: Player, uid: string, aimTarget: Vector3)
		ThrowService.TryThrow(player, uid, aimTarget)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastThrowAt[player] = nil
	end)
end

return ThrowService
