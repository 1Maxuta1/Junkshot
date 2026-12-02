--!strict
--[[
	CompanionController: animates every companion (Workspace.Companions) on this client.
	Each companion trails its owner (behind and to the side), glides smoothly, bobs while idle,
	hops a little while following and turns towards where it is going. Only companions within
	ANIMATE_RANGE of the camera are updated. Local only: nothing is sent to the server.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CompanionController = {}

local OFFSET = Vector3.new(2.6, 0, 3.2) -- right / behind the owner
local ANIMATE_RANGE = 160
local SHARPNESS = 6
local GROUND_DROP = 3 -- studs from the owner's root down to their feet

type State = { Position: Vector3, Yaw: number, Phase: number, Homes: { [BasePart]: CFrame } }
local states: { [Model]: State } = {}

local function ownerRoot(model: Model): BasePart?
	local userId = model:GetAttribute("OwnerUserId")
	local owner = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	local character = if owner ~= nil then owner.Character else nil
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	return if root ~= nil and root:IsA("BasePart") then root else nil
end

-- Moves the parts that have an "Anim" attribute (Util/CosmeticModels), around
-- the part's "Joint" (a point relative to the companion's pivot).
local function animate(model: Model, state: State, t: number)
	local pivot = model:GetPivot()
	for _, part in model:GetChildren() do
		local kind = part:GetAttribute("Anim")
		if kind == nil or not part:IsA("BasePart") then
			continue
		end
		local home = state.Homes[part]
		if home == nil then
			home = pivot:ToObjectSpace(part.CFrame)
			state.Homes[part] = home
		end
		local offset = home :: CFrame
		local order = part:GetAttribute("Order") or 0
		local joint = part:GetAttribute("Joint") or Vector3.zero
		local function around(turn: CFrame): CFrame
			return CFrame.new(joint) * turn * CFrame.new(-joint) * offset
		end
		if kind == "Blink" then
			part.Transparency = if t % 3.7 < 0.13 then 1 else 0
			part.CFrame = pivot * offset
		elseif kind == "Tail" then
			part.CFrame = pivot * around(CFrame.Angles(math.sin(t * 2.1) * 0.08, math.sin(t * 3.2 - order * 0.55) * 0.07 * (order + 1), 0))
		elseif kind == "Wave" then
			part.CFrame = pivot * around(CFrame.Angles(math.sin(t * 2.6 + order * math.pi) * 0.3, 0, 0))
		elseif kind == "Ear" then
			local twitch = if (t + order) % 2.9 < 0.25 then math.sin(t * 40) * 0.18 else 0
			part.CFrame = pivot * around(CFrame.Angles(0, 0, twitch))
		elseif kind == "Orbit" then
			part.CFrame = pivot * CFrame.new(0, math.sin(t * 2 + order * 2) * 0.25, 0) * CFrame.Angles(0, t * 1.4, 0) * offset
		elseif kind == "Bounce" then
			part.CFrame = pivot * CFrame.new(0, math.sin(t * 5) * 0.07, 0) * offset
		end
	end
end

local function step(dt: number)
	local folder = Workspace:FindFirstChild("Companions")
	local camera = Workspace.CurrentCamera
	if folder == nil or camera == nil then
		return
	end
	local alpha = 1 - math.exp(-SHARPNESS * dt)
	for _, model in folder:GetChildren() do
		if not model:IsA("Model") then
			continue
		end
		local root = ownerRoot(model)
		if root == nil or (root.Position - camera.CFrame.Position).Magnitude > ANIMATE_RANGE then
			continue
		end
		local state = states[model]
		local goal = (root.CFrame * CFrame.new(OFFSET)).Position - Vector3.new(0, GROUND_DROP, 0)
		if state == nil then
			state = { Position = goal, Yaw = 0, Phase = math.random() * 10, Homes = {} }
			states[model] = state
			model.AncestryChanged:Connect(function()
				if not model:IsDescendantOf(Workspace) then
					states[model] = nil
				end
			end)
		end
		local s = state :: State
		local before = s.Position
		if (goal - before).Magnitude > 40 then
			s.Position = goal -- teleported owner: jump straight there
		else
			s.Position = before:Lerp(goal, alpha)
		end
		local moved = s.Position - before
		local speed = moved.Magnitude / math.max(dt, 1e-3)
		if Vector3.new(moved.X, 0, moved.Z).Magnitude > 0.02 then
			s.Yaw = math.atan2(-moved.X, -moved.Z)
		else
			local look = root.CFrame.LookVector
			s.Yaw = math.atan2(-look.X, -look.Z)
		end
		s.Phase += dt * (if speed > 2 then 9 else 2.2)
		local bob = if speed > 2 then math.abs(math.sin(s.Phase)) * 0.45 else math.sin(s.Phase) * 0.12 + 0.12
		local tilt = if speed > 2 then math.sin(s.Phase) * 0.12 else 0
		model:PivotTo(CFrame.new(s.Position + Vector3.new(0, bob, 0)) * CFrame.Angles(0, s.Yaw, tilt))
		animate(model, s, os.clock())
	end
end

function CompanionController.Start()
	RunService.RenderStepped:Connect(step)
	-- A band of light running over the titles of paid cosmetics.
	local colorTimer, motionTimer = 0, 0
	RunService.Heartbeat:Connect(function(dt: number)
		local offset = Vector2.new((os.clock() * 0.6) % 2 - 1, 0)
		for _, gradient in CollectionService:GetTagged("TitleShimmer") do
			(gradient :: UIGradient).Offset = offset
		end
		-- Rainbow names and trails: new colors 20 times a second is smooth and cheap.
		colorTimer += dt
		if colorTimer >= 0.05 then
			colorTimer = 0
			local t = os.clock() * 0.25
			local points = {}
			for index = 0, 6 do
				points[index + 1] = ColorSequenceKeypoint.new(index / 6, Color3.fromHSV((t + index / 7) % 1, 0.72, 1))
			end
			local name = ColorSequence.new(points)
			for _, gradient in CollectionService:GetTagged("RainbowName") do
				(gradient :: UIGradient).Color = name
			end
			for _, trail in CollectionService:GetTagged("RainbowTrail") do
				local hue = ((trail:GetAttribute("Hue") or 0) + t) % 1
				;(trail :: Trail).Color = ColorSequence.new(Color3.fromHSV(hue, 1, 0.85), Color3.fromHSV((hue + 0.18) % 1, 1, 0.8))
			end
		end
		-- Trail particles only while their owner moves, and not with Lite graphics.
		motionTimer += dt
		if motionTimer >= 0.15 then
			motionTimer = 0
			local lite = Players.LocalPlayer:GetAttribute("LiteGraphics") == true
			for _, emitter in CollectionService:GetTagged("TrailParticle") do
				local attachment = emitter.Parent
				local holder = if attachment ~= nil then attachment.Parent else nil
				if holder ~= nil and holder:IsA("BasePart") then
					(emitter :: ParticleEmitter).Enabled = not lite and holder.AssemblyLinearVelocity.Magnitude > 3
				end
			end
		end
	end)
end

return CompanionController
