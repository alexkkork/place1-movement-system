--!strict
-- Original dual-rig slide controller for the Place1 movement package.

local Debris = game:GetService("Debris")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LOCAL_PLAYER = Players.LocalPlayer

local SLIDE_KEYBOARD_KEYS = {
	[Enum.KeyCode.C] = true,
	[Enum.KeyCode.B] = true,
}

local INITIAL_SPEED = 120
local MAX_INITIAL_SPEED = 160
local END_SPEED = 32
local BASE_DURATION = 2.9
local MAX_DURATION = 3.4
local STEER_RATE = 5.2
local AIR_GRACE = 0.22
local QUEUE_WINDOW = 1.6
local RESTART_COOLDOWN = 0.16
local CAMERA_DROP = -0.68
local CAMERA_BIND_NAME = "Place1SlideCamera_" .. tostring(LOCAL_PLAYER.UserId)

local character: Model? = nil
local humanoid: Humanoid? = nil
local rootPart: BasePart? = nil
local groundRayParams: RaycastParams? = nil
local deathConnection: RBXScriptConnection? = nil
local attachSerial = 0

local sliding = false
local slideQueued = false
local queueExpiresAt = 0
local slideStartedAt = 0
local slideDuration = BASE_DURATION
local slideInitialSpeed = INITIAL_SPEED
local slideSpeed = 0
local slideDirection = Vector3.new(0, 0, -1)
local slopeBonus = 0
local lostGroundAt: number? = nil
local lastSlideEndedAt = -math.huge
local slideGeneration = 0

local savedWalkSpeed: number? = nil
local savedAutoRotate: boolean? = nil
local slideTrack: AnimationTrack? = nil
local slideDustAttachment: Attachment? = nil
local fallbackBaseTransforms: {[Motor6D]: CFrame} = {}
local fallbackMotors: {[string]: Motor6D} = {}
local usingPoseFallback = false

local cameraDrop = 0
local cameraDropTarget = 0

local function horizontal(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function safeUnit(vector: Vector3, fallback: Vector3): Vector3
	if vector.Magnitude > 1e-4 then
		return vector.Unit
	end
	return fallback
end

local function setCharacterAttribute(name: string, value: any)
	local currentCharacter = character
	if currentCharacter and currentCharacter.Parent then
		currentCharacter:SetAttribute(name, value)
	end
end

local function isGrounded(): boolean
	local currentHumanoid = humanoid
	if not currentHumanoid or currentHumanoid.Health <= 0 then
		return false
	end
	if currentHumanoid.FloorMaterial ~= Enum.Material.Air then
		return true
	end
	local currentRoot = rootPart
	local params = groundRayParams
	if not currentRoot or not params then
		return false
	end
	local standingDistance = currentHumanoid.HipHeight + currentRoot.Size.Y * 0.5
	local rayLength = standingDistance + 0.75
	local hit = Workspace:Raycast(currentRoot.Position, Vector3.new(0, -rayLength, 0), params)
	return hit ~= nil and hit.Distance <= standingDistance + 0.38
end

local function getGroundHit(): RaycastResult?
	local currentRoot = rootPart
	local params = groundRayParams
	if not currentRoot or not params then
		return nil
	end
	return Workspace:Raycast(currentRoot.Position + Vector3.new(0, 0.5, 0), Vector3.new(0, -4.8, 0), params)
end

local function clearPoseFallback()
	for motor, baseTransform in fallbackBaseTransforms do
		if motor.Parent then
			motor.Transform = baseTransform
		end
	end
	table.clear(fallbackBaseTransforms)
	table.clear(fallbackMotors)
	usingPoseFallback = false
end

local function collectPoseFallback(currentCharacter: Model)
	clearPoseFallback()
	for _, descendant in currentCharacter:GetDescendants() do
		if descendant:IsA("Motor6D") then
			local name = descendant.Name
			if name == "Root" or name == "RootJoint" or name == "Waist"
				or name == "Left Hip" or name == "Right Hip"
				or name == "LeftHip" or name == "RightHip"
				or name == "Left Shoulder" or name == "Right Shoulder"
				or name == "LeftShoulder" or name == "RightShoulder" then
				fallbackMotors[name] = descendant
				fallbackBaseTransforms[descendant] = descendant.Transform
			end
		end
	end
	usingPoseFallback = next(fallbackBaseTransforms) ~= nil
end

local function fallbackOffsetFor(name: string, sway: number): CFrame
	if name == "Root" or name == "RootJoint" then
		return CFrame.new(0, -0.34, 0.18) * CFrame.Angles(math.rad(-22), 0, sway * 0.25)
	elseif name == "Waist" then
		return CFrame.Angles(math.rad(-14), 0, sway * 0.5)
	elseif name == "Left Hip" or name == "LeftHip" then
		return CFrame.Angles(math.rad(26), 0, math.rad(-5))
	elseif name == "Right Hip" or name == "RightHip" then
		return CFrame.Angles(math.rad(10), 0, math.rad(5))
	elseif name == "Left Shoulder" or name == "LeftShoulder" then
		return CFrame.Angles(math.rad(-34), 0, math.rad(-22) + sway)
	elseif name == "Right Shoulder" or name == "RightShoulder" then
		return CFrame.Angles(math.rad(-34), 0, math.rad(22) - sway)
	end
	return CFrame.identity
end

local function updatePoseFallback(now: number)
	if not usingPoseFallback or not sliding then
		return
	end
	local sway = math.sin((now - slideStartedAt) * 10) * math.rad(2.2)
	for name, motor in fallbackMotors do
		local baseTransform = fallbackBaseTransforms[motor]
		if baseTransform and motor.Parent then
			motor.Transform = baseTransform * fallbackOffsetFor(name, sway)
		end
	end
end

local function validAnimationId(animation: Animation): boolean
	local numericId = string.match(animation.AnimationId, "%d+")
	return numericId ~= nil and (tonumber(numericId) or 0) > 0
end

local function movementAssets(): Instance?
	local animationAssets = ReplicatedStorage:FindFirstChild("AnimationAssets")
	if not animationAssets then
		return nil
	end
	return animationAssets:FindFirstChild("Movement")
end

local function loadAnimationTrack(): (AnimationTrack?, string)
	local currentHumanoid = humanoid
	if not currentHumanoid then
		return nil, "Procedural"
	end

	local animator = currentHumanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = currentHumanoid
	end

	local assets = movementAssets()
	if not assets then
		return nil, "Procedural"
	end

	local isR6 = currentHumanoid.RigType == Enum.HumanoidRigType.R6
	local runtimeName = if isR6 then "SlideRuntimeR6" else "SlideRuntime"
	local sequenceName = if isR6 then "SlideR6" else "Slide"
	local runtimeAnimation = assets:FindFirstChild(runtimeName)

	if runtimeAnimation and runtimeAnimation:IsA("Animation") and validAnimationId(runtimeAnimation) then
		local ok, loadedTrack = pcall(function()
			return animator:LoadAnimation(runtimeAnimation)
		end)
		if ok and loadedTrack then
			return loadedTrack, "RuntimeAnimation"
		end
	end

	if RunService:IsStudio() then
		local sequence = assets:FindFirstChild(sequenceName)
		if sequence and sequence:IsA("KeyframeSequence") then
			local ok, loadedTrack = pcall(function()
				local temporaryAnimation = Instance.new("Animation")
				temporaryAnimation.AnimationId = KeyframeSequenceProvider:RegisterKeyframeSequence(sequence)
				local track = animator:LoadAnimation(temporaryAnimation)
				temporaryAnimation:Destroy()
				return track
			end)
			if ok and loadedTrack then
				return loadedTrack, "StudioSequence"
			end
		end
	end

	return nil, "Procedural"
end

local function startSlideAnimation()
	local currentCharacter = character
	if not currentCharacter then
		return
	end

	local track, source = loadAnimationTrack()
	slideTrack = track
	setCharacterAttribute("MovementSlideAnimation", source)
	if track then
		local played = pcall(function()
			track.Priority = Enum.AnimationPriority.Action4
			track.Looped = true
			track:Play(0.08, 1, 1.25)
		end)
		if not played then
			slideTrack = nil
			track:Destroy()
			setCharacterAttribute("MovementSlideAnimation", "Procedural")
			collectPoseFallback(currentCharacter)
		end
	else
		collectPoseFallback(currentCharacter)
	end
end

local function stopSlideAnimation()
	local track = slideTrack
	slideTrack = nil
	if track then
		pcall(function()
			track:Stop(0.16)
			track:Destroy()
		end)
	end
	clearPoseFallback()
end

local function startDust()
	local currentRoot = rootPart
	local assets = movementAssets()
	if not currentRoot or not assets then
		return
	end
	local dustTemplate = assets:FindFirstChild("SlideDust")
	if not dustTemplate or not dustTemplate:IsA("ParticleEmitter") then
		return
	end

	local attachment = Instance.new("Attachment")
	attachment.Name = "MovementSlideDustAttachment"
	attachment.Position = Vector3.new(0, -1.65, 0.72)
	attachment.Parent = currentRoot

	local emitter = dustTemplate:Clone()
	emitter.Enabled = true
	emitter.Parent = attachment
	slideDustAttachment = attachment
end

local function stopDust(immediate: boolean)
	local attachment = slideDustAttachment
	slideDustAttachment = nil
	if not attachment then
		return
	end
	for _, child in attachment:GetChildren() do
		if child:IsA("ParticleEmitter") then
			child.Enabled = false
		end
	end
	if immediate then
		attachment:Destroy()
	else
		Debris:AddItem(attachment, 3.2)
	end
end

local function restoreHumanoidOwnership()
	local currentHumanoid = humanoid
	if currentHumanoid and currentHumanoid.Parent then
		if savedWalkSpeed ~= nil then
			currentHumanoid.WalkSpeed = savedWalkSpeed
		end
		if savedAutoRotate ~= nil then
			currentHumanoid.AutoRotate = savedAutoRotate
		end
	end
	savedWalkSpeed = nil
	savedAutoRotate = nil
end

local function stopSlide(reason: string, immediateCleanup: boolean?)
	if not sliding then
		return
	end

	sliding = false
	lastSlideEndedAt = os.clock()
	cameraDropTarget = 0
	setCharacterAttribute("MovementSliding", false)
	setCharacterAttribute("MovementSlideSpeed", 0)
	setCharacterAttribute("MovementSlideState", "Idle")
	setCharacterAttribute("MovementSlideEndReason", reason)
	stopSlideAnimation()
	stopDust(immediateCleanup == true)
	restoreHumanoidOwnership()
	lostGroundAt = nil
	slopeBonus = 0
end

local function cancelQueue(reason: string)
	if not slideQueued then
		return
	end
	slideQueued = false
	queueExpiresAt = 0
	setCharacterAttribute("MovementSlideQueued", false)
	setCharacterAttribute("MovementSlideState", "Idle")
	setCharacterAttribute("MovementSlideEndReason", reason)
end

local function startSlide(): boolean
	local currentCharacter = character
	local currentHumanoid = humanoid
	local currentRoot = rootPart
	if not currentCharacter or not currentHumanoid or not currentRoot then
		return false
	end
	if sliding or currentHumanoid.Health <= 0 or currentHumanoid.Sit then
		return false
	end
	if os.clock() - lastSlideEndedAt < RESTART_COOLDOWN then
		return false
	end
	if currentCharacter:GetAttribute("MovementTraversalActive") == true then
		return false
	end
	if not isGrounded() then
		return false
	end

	local move = horizontal(currentHumanoid.MoveDirection)
	local currentVelocity = horizontal(currentRoot.AssemblyLinearVelocity)
	if move.Magnitude < 0.1 and currentVelocity.Magnitude < 7 then
		return false
	end

	local velocityDirection = safeUnit(currentVelocity, horizontal(currentRoot.CFrame.LookVector))
	local desiredDirection = safeUnit(move, velocityDirection)
	local combinedDirection = desiredDirection * 0.7 + velocityDirection * 0.3
	slideDirection = safeUnit(combinedDirection, desiredDirection)
	slideInitialSpeed = math.clamp(math.max(INITIAL_SPEED, currentVelocity.Magnitude * 1.2), INITIAL_SPEED, MAX_INITIAL_SPEED)
	slideSpeed = slideInitialSpeed
	slideDuration = math.clamp(BASE_DURATION + (slideInitialSpeed - INITIAL_SPEED) / 80, BASE_DURATION, MAX_DURATION)
	slideStartedAt = os.clock()
	slopeBonus = 0
	lostGroundAt = nil
	slideGeneration += 1

	slideQueued = false
	queueExpiresAt = 0
	sliding = true
	savedWalkSpeed = currentHumanoid.WalkSpeed
	savedAutoRotate = currentHumanoid.AutoRotate
	currentHumanoid.WalkSpeed = 0
	currentHumanoid.AutoRotate = false

	cameraDropTarget = CAMERA_DROP
	setCharacterAttribute("MovementSliding", true)
	setCharacterAttribute("MovementSlideQueued", false)
	setCharacterAttribute("MovementSlideState", "Sliding")
	setCharacterAttribute("MovementSlideEndReason", "")
	setCharacterAttribute("MovementSlideSpeed", slideSpeed)
	setCharacterAttribute("MovementSlideInitialSpeed", slideInitialSpeed)
	setCharacterAttribute("MovementSlideDuration", slideDuration)
	setCharacterAttribute("MovementSlideStartedAt", Workspace:GetServerTimeNow())
	setCharacterAttribute("MovementSlideRig", currentHumanoid.RigType.Name)
	setCharacterAttribute("MovementSlideJumped", false)

	startSlideAnimation()
	startDust()
	return true
end

local function queueOrStartSlide()
	local currentCharacter = character
	local currentHumanoid = humanoid
	if not currentCharacter or not currentHumanoid or currentHumanoid.Health <= 0 then
		return
	end
	if currentCharacter:GetAttribute("MovementTraversalActive") == true then
		return
	end
	if sliding then
		return
	end

	if isGrounded() then
		startSlide()
	else
		slideQueued = true
		queueExpiresAt = os.clock() + QUEUE_WINDOW
		setCharacterAttribute("MovementSlideQueued", true)
		setCharacterAttribute("MovementSlideState", "Queued")
		setCharacterAttribute("MovementSlideEndReason", "")
	end
end

local function performSlideJump()
	local currentCharacter = character
	local currentHumanoid = humanoid
	local currentRoot = rootPart
	if not sliding or not currentCharacter or not currentHumanoid or not currentRoot then
		return
	end

	local move = horizontal(currentHumanoid.MoveDirection)
	local jumpDirection = slideDirection
	if move.Magnitude > 0.1 then
		jumpDirection = safeUnit(slideDirection * 0.7 + move.Unit * 0.3, slideDirection)
	end
	local horizontalBoost = math.clamp(math.max(155, slideSpeed * 1.25), 155, 220)
	local verticalBoost = math.clamp(70 + (horizontalBoost - 155) * 0.12, 70, 80)
	local jumpVelocity = jumpDirection * horizontalBoost + Vector3.new(0, verticalBoost, 0)

	local generation = slideGeneration
	stopSlide("SlideJump")
	setCharacterAttribute("MovementSlideJumped", true)
	setCharacterAttribute("MovementSlideJumpAt", Workspace:GetServerTimeNow())
	setCharacterAttribute("MovementSlideJumpSpeed", horizontalBoost)
	setCharacterAttribute("MovementSlideJumpDirection", jumpDirection)
	setCharacterAttribute("MovementSlideJumpVelocity", jumpVelocity)
	currentRoot.AssemblyLinearVelocity = jumpVelocity
	currentHumanoid.Jump = true
	currentHumanoid:ChangeState(Enum.HumanoidStateType.Jumping)

	task.delay(0.25, function()
		if character == currentCharacter and slideGeneration == generation then
			setCharacterAttribute("MovementSlideJumped", false)
		end
	end)
end

local function updateSlide(dt: number, now: number)
	local currentCharacter = character
	local currentHumanoid = humanoid
	local currentRoot = rootPart
	if not sliding or not currentCharacter or not currentHumanoid or not currentRoot then
		return
	end
	if currentHumanoid.Health <= 0 then
		stopSlide("Died", true)
		return
	end
	if currentCharacter:GetAttribute("MovementTraversalActive") == true then
		stopSlide("Traversal")
		return
	end

	local humanoidState = currentHumanoid:GetState()
	if currentHumanoid.Sit or humanoidState == Enum.HumanoidStateType.Seated
		or humanoidState == Enum.HumanoidStateType.Climbing
		or humanoidState == Enum.HumanoidStateType.Swimming then
		stopSlide("HumanoidState")
		return
	end

	local elapsed = now - slideStartedAt
	if elapsed >= slideDuration then
		stopSlide("Completed")
		return
	end

	local move = horizontal(currentHumanoid.MoveDirection)
	if move.Magnitude > 0.1 then
		local desired = move.Unit
		local steerAlpha = 1 - math.exp(-STEER_RATE * dt)
		slideDirection = safeUnit(slideDirection:Lerp(desired, steerAlpha), slideDirection)
	end

	local normalizedTime = math.clamp(elapsed / slideDuration, 0, 1)
	local smoothTime = normalizedTime * normalizedTime * (3 - 2 * normalizedTime)
	local baseSpeed = slideInitialSpeed + (END_SPEED - slideInitialSpeed) * smoothTime
	local groundHit = getGroundHit()
	local targetVelocity: Vector3

	if groundHit then
		lostGroundAt = nil
		local normal = groundHit.Normal
		local tangentDirection = slideDirection - normal * slideDirection:Dot(normal)
		tangentDirection = safeUnit(tangentDirection, slideDirection)

		local gravity = Vector3.new(0, -Workspace.Gravity, 0)
		local slopeGravity = gravity - normal * gravity:Dot(normal)
		local alongSlope = slopeGravity:Dot(tangentDirection)
		slopeBonus = math.clamp(slopeBonus + alongSlope * dt * 0.55, -22, 38)
		slopeBonus *= math.exp(-0.55 * dt)
		slideSpeed = math.clamp(baseSpeed + slopeBonus, 24, MAX_INITIAL_SPEED + 28)

		local groundVelocity = tangentDirection * slideSpeed - normal * 1.5
		targetVelocity = Vector3.new(groundVelocity.X, math.clamp(groundVelocity.Y, -34, 18), groundVelocity.Z)
	else
		if lostGroundAt == nil then
			lostGroundAt = now
		elseif now - lostGroundAt > AIR_GRACE then
			stopSlide("LeftGround")
			return
		end
		slideSpeed = math.clamp(baseSpeed + slopeBonus, 24, MAX_INITIAL_SPEED + 28)
		local existingY = currentRoot.AssemblyLinearVelocity.Y
		targetVelocity = slideDirection * slideSpeed + Vector3.new(0, existingY, 0)
	end

	currentHumanoid.WalkSpeed = 0
	currentHumanoid.AutoRotate = false
	currentRoot.AssemblyLinearVelocity = targetVelocity
	setCharacterAttribute("MovementSlideSpeed", slideSpeed)
	setCharacterAttribute("MovementSlideElapsed", elapsed)
	updatePoseFallback(now)
end

local function updateQueue()
	if not slideQueued or sliding then
		return
	end
	local now = os.clock()
	if now > queueExpiresAt then
		cancelQueue("QueueExpired")
		return
	end
	if isGrounded() then
		startSlide()
	end
end

local function cleanupCharacter(immediate: boolean)
	if deathConnection then
		deathConnection:Disconnect()
		deathConnection = nil
	end
	if sliding then
		stopSlide("CharacterCleanup", immediate)
	else
		stopSlideAnimation()
		stopDust(immediate)
		restoreHumanoidOwnership()
	end
	cancelQueue("CharacterCleanup")
	if immediate then
		cameraDrop = 0
		cameraDropTarget = 0
	end
	character = nil
	humanoid = nil
	rootPart = nil
	groundRayParams = nil
end

local function attachCharacter(newCharacter: Model)
	attachSerial += 1
	local serial = attachSerial
	cleanupCharacter(true)
	local newHumanoid = newCharacter:WaitForChild("Humanoid", 10)
	local newRoot = newCharacter:WaitForChild("HumanoidRootPart", 10)
	if serial ~= attachSerial or newCharacter.Parent == nil or LOCAL_PLAYER.Character ~= newCharacter then
		return
	end
	if not newHumanoid or not newHumanoid:IsA("Humanoid") or not newRoot or not newRoot:IsA("BasePart") then
		return
	end

	character = newCharacter
	humanoid = newHumanoid
	rootPart = newRoot
	lastSlideEndedAt = -math.huge

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {newCharacter}
	params.IgnoreWater = true
	params.RespectCanCollide = true
	groundRayParams = params

	newCharacter:SetAttribute("MovementSliding", false)
	newCharacter:SetAttribute("MovementSlideQueued", false)
	newCharacter:SetAttribute("MovementSlideState", "Idle")
	newCharacter:SetAttribute("MovementSlideSpeed", 0)
	newCharacter:SetAttribute("MovementSlideElapsed", 0)
	newCharacter:SetAttribute("MovementSlideJumped", false)
	newCharacter:SetAttribute("MovementSlideJumpSpeed", 0)
	newCharacter:SetAttribute("MovementSlideJumpDirection", Vector3.zero)
	newCharacter:SetAttribute("MovementSlideJumpVelocity", Vector3.zero)
	newCharacter:SetAttribute("MovementSlideJumpCarrySpeed", 0)
	newCharacter:SetAttribute("MovementSlideRig", newHumanoid.RigType.Name)

	deathConnection = newHumanoid.Died:Connect(function()
		stopSlide("Died", true)
		cancelQueue("Died")
	end)
end

UserInputService.InputBegan:Connect(function(input: InputObject, _gameProcessed: boolean)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if SLIDE_KEYBOARD_KEYS[input.KeyCode] or input.KeyCode == Enum.KeyCode.ButtonB then
		queueOrStartSlide()
	elseif input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
		if sliding then
			performSlideJump()
		end
	end
end)

UserInputService.JumpRequest:Connect(function()
	if sliding then
		performSlideJump()
	end
end)

RunService.Heartbeat:Connect(function(dt: number)
	local now = os.clock()
	updateQueue()
	updateSlide(dt, now)
end)

RunService:BindToRenderStep(CAMERA_BIND_NAME, Enum.RenderPriority.Camera.Value + 10, function(dt: number)
	local response = if cameraDropTarget < cameraDrop then 11 else 5.5
	cameraDrop += (cameraDropTarget - cameraDrop) * (1 - math.exp(-response * dt))
	if math.abs(cameraDrop) < 0.001 and cameraDropTarget == 0 then
		cameraDrop = 0
		return
	end

	local currentCharacter = character
	local currentCamera = Workspace.CurrentCamera
	if not currentCharacter or not currentCamera
		or currentCamera.CameraType == Enum.CameraType.Scriptable then
		return
	end
	local subject = currentCamera.CameraSubject
	if subject and (subject == humanoid or subject:IsDescendantOf(currentCharacter)) then
		currentCamera.CFrame = CFrame.new(0, cameraDrop, 0) * currentCamera.CFrame
	end
end)

LOCAL_PLAYER.CharacterAdded:Connect(attachCharacter)
LOCAL_PLAYER.CharacterRemoving:Connect(function(removingCharacter: Model)
	if character == removingCharacter then
		attachSerial += 1
		cleanupCharacter(true)
	end
end)

script.Destroying:Connect(function()
	attachSerial += 1
	cleanupCharacter(true)
	RunService:UnbindFromRenderStep(CAMERA_BIND_NAME)
end)

if LOCAL_PLAYER.Character then
	task.defer(attachCharacter, LOCAL_PLAYER.Character)
end
