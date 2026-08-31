local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer

local currentCharacter = nil
local humanoid = nil
local rootPart = nil
local joints = {}
local appliedOffsets = {}
local phase = 0
local movementWeight = 0
local effectWeight = 1
local characterGeneration = 0
local cleanedUp = false

local function removeAppliedOffsets()
	for joint, offset in pairs(appliedOffsets) do
		if joint.Parent then
			joint.Transform = joint.Transform * offset:Inverse()
		end
	end
	table.clear(appliedOffsets)
end

local function addJoint(label, joint)
	if joint and joint:IsA("Motor6D") then
		joints[label] = joint
	end
end

local function findLimbJoints(character)
	table.clear(joints)
	local upperTorso = character:FindFirstChild("UpperTorso")
	local lowerTorso = character:FindFirstChild("LowerTorso")
	local torso = character:FindFirstChild("Torso")

	if upperTorso and lowerTorso then
		addJoint("leftShoulder", upperTorso:FindFirstChild("LeftShoulder"))
		addJoint("rightShoulder", upperTorso:FindFirstChild("RightShoulder"))
		addJoint("leftHip", lowerTorso:FindFirstChild("LeftHip"))
		addJoint("rightHip", lowerTorso:FindFirstChild("RightHip"))
	elseif torso then
		addJoint("leftShoulder", torso:FindFirstChild("Left Shoulder"))
		addJoint("rightShoulder", torso:FindFirstChild("Right Shoulder"))
		addJoint("leftHip", torso:FindFirstChild("Left Hip"))
		addJoint("rightHip", torso:FindFirstChild("Right Hip"))
	end
end

local function detachCharacter()
	removeAppliedOffsets()
	table.clear(joints)
	currentCharacter = nil
	humanoid = nil
	rootPart = nil
	phase = 0
	movementWeight = 0
	effectWeight = 1
end

local function attachCharacter(character)
	characterGeneration += 1
	local generation = characterGeneration
	detachCharacter()
	currentCharacter = character

	task.defer(function()
		local foundHumanoid = character:WaitForChild("Humanoid", 5)
		local foundRoot = character:WaitForChild("HumanoidRootPart", 5)
		if generation ~= characterGeneration or currentCharacter ~= character then
			return
		end

		if foundHumanoid and foundHumanoid:IsA("Humanoid") then
			humanoid = foundHumanoid
		end
		if foundRoot and foundRoot:IsA("BasePart") then
			rootPart = foundRoot
		end
		findLimbJoints(character)
	end)
end

local function stateIsActive(name)
	local character = currentCharacter
	if not character then
		return false
	end

	if character:GetAttribute(name) == true then
		return true
	end
	if humanoid and humanoid:GetAttribute(name) == true then
		return true
	end
	if localPlayer:GetAttribute(name) == true then
		return true
	end

	local valueObject = character:FindFirstChild(name)
	return valueObject and valueObject:IsA("BoolValue") and valueObject.Value or false
end

local function applyOffset(joint, offset)
	if joint and joint.Parent then
		joint.Transform = joint.Transform * offset
		appliedOffsets[joint] = offset
	end
end

local function beforeAnimation()
	removeAppliedOffsets()
end

local function afterAnimation(deltaTime)
	local character = currentCharacter
	local activeHumanoid = humanoid
	local root = rootPart
	if not character or not character.Parent or not activeHumanoid or not root or not root.Parent then
		return
	end

	if not next(joints) then
		findLimbJoints(character)
	end

	local dt = math.min(deltaTime, 0.1)
	local disabledByMovementState = stateIsActive("MovementSliding") or stateIsActive("MovementTraversalActive")
	local gateTarget = disabledByMovementState and 0 or 1
	local gateAlpha = 1 - math.exp(-14 * dt)
	effectWeight += (gateTarget - effectWeight) * gateAlpha

	local velocity = root.AssemblyLinearVelocity
	local planarSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local moveDirection = activeHumanoid.MoveDirection
	local moveMagnitude = math.clamp(moveDirection.Magnitude, 0, 1)
	local grounded = activeHumanoid.FloorMaterial ~= Enum.Material.Air
	local airScale = grounded and 1 or 0.22
	local targetMovementWeight = math.clamp(planarSpeed / 16, 0, 1.3) * moveMagnitude * airScale
	local movementAlpha = 1 - math.exp(-10 * dt)
	movementWeight += (targetMovementWeight - movementWeight) * movementAlpha

	local localMove = root.CFrame:VectorToObjectSpace(moveDirection)
	local strafe = math.clamp(localMove.X, -1, 1) * movementWeight * effectWeight
	local reverse = localMove.Z > 0.15 and -1 or 1
	phase += dt * (7.5 + math.min(planarSpeed, 32) * 0.24) * math.max(moveMagnitude, 0.08)

	local stride = math.sin(phase) * movementWeight * effectWeight * reverse
	local doubleStep = math.sin(phase * 2) * movementWeight * effectWeight
	local idleSway = math.sin(os.clock() * 1.6) * (1 - math.clamp(movementWeight, 0, 1)) * effectWeight

	local armPitch = math.rad(5.5) * stride
	local legPitch = math.rad(4.5) * stride
	local shoulderLean = math.rad(2.4) * strafe
	local hipLean = math.rad(1.6) * strafe
	local shoulderBob = doubleStep * 0.008
	local rightLift = math.max(stride, 0) * 0.018
	local leftLift = math.max(-stride, 0) * 0.018
	local breathing = math.rad(0.55) * idleSway

	applyOffset(
		joints.rightShoulder,
		CFrame.new(strafe * 0.008, shoulderBob, 0) * CFrame.Angles(-armPitch + breathing, 0, -shoulderLean)
	)
	applyOffset(
		joints.leftShoulder,
		CFrame.new(strafe * 0.008, -shoulderBob, 0) * CFrame.Angles(armPitch + breathing, 0, -shoulderLean)
	)
	applyOffset(
		joints.rightHip,
		CFrame.new(strafe * 0.006, rightLift, 0) * CFrame.Angles(legPitch, 0, -hipLean)
	)
	applyOffset(
		joints.leftHip,
		CFrame.new(strafe * 0.006, leftLift, 0) * CFrame.Angles(-legPitch, 0, -hipLean)
	)
end

local function cleanup()
	if cleanedUp then
		return
	end
	cleanedUp = true
	characterGeneration += 1
	detachCharacter()
end

RunService.PreAnimation:Connect(beforeAnimation)
RunService.PreSimulation:Connect(afterAnimation)

localPlayer.CharacterAdded:Connect(attachCharacter)
localPlayer.CharacterRemoving:Connect(function(character)
	if character == currentCharacter then
		characterGeneration += 1
		detachCharacter()
	end
end)

if localPlayer.Character then
	attachCharacter(localPlayer.Character)
end

script.Destroying:Connect(cleanup)
