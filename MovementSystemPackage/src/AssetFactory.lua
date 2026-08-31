--!strict
-- Creates the original R6/R15 slide poses and dust used by this MIT package.

local AssetFactory = {}

local PACKAGE_ID = "Place1MovementSystem"
local PACKAGE_VERSION = 2

local function markOwned(instance: Instance)
	instance:SetAttribute("MovementPackageId", PACKAGE_ID)
	instance:SetAttribute("MovementPackageVersion", PACKAGE_VERSION)
end

local function addPose(parent: Instance, name: string, poseCFrame: CFrame): Pose
	local pose = Instance.new("Pose")
	pose.Name = name
	pose.CFrame = poseCFrame
	pose.Weight = 1
	pose.EasingStyle = Enum.PoseEasingStyle.Cubic
	pose.EasingDirection = Enum.PoseEasingDirection.InOut
	pose.Parent = parent
	return pose
end

local function createR15SlideKeyframe(
	time: number,
	swayDegrees: number,
	cycle: number
): Keyframe
	local sway = math.rad(swayDegrees)
	local cycleAngle = math.rad(cycle)
	local keyframe = Instance.new("Keyframe")
	keyframe.Name = string.format("R15Slide_%.2f", time)
	keyframe.Time = time

	local root = addPose(keyframe, "HumanoidRootPart", CFrame.identity)
	local lowerTorso = addPose(
		root,
		"LowerTorso",
		CFrame.new(0, -0.34, 0.2)
			* CFrame.Angles(math.rad(-23), 0, sway)
	)
	local upperTorso = addPose(
		lowerTorso,
		"UpperTorso",
		CFrame.Angles(math.rad(-11), 0, -sway * 0.35)
	)
	addPose(
		upperTorso,
		"Head",
		CFrame.Angles(math.rad(26), 0, -sway * 0.5)
	)

	local leftUpperArm = addPose(
		upperTorso,
		"LeftUpperArm",
		CFrame.Angles(math.rad(-42) + cycleAngle * 0.2, 0, math.rad(-27))
	)
	local leftLowerArm = addPose(
		leftUpperArm,
		"LeftLowerArm",
		CFrame.Angles(math.rad(-28), 0, math.rad(-8))
	)
	addPose(leftLowerArm, "LeftHand", CFrame.Angles(math.rad(-8), 0, 0))

	local rightUpperArm = addPose(
		upperTorso,
		"RightUpperArm",
		CFrame.Angles(math.rad(-42) - cycleAngle * 0.2, 0, math.rad(27))
	)
	local rightLowerArm = addPose(
		rightUpperArm,
		"RightLowerArm",
		CFrame.Angles(math.rad(-28), 0, math.rad(8))
	)
	addPose(rightLowerArm, "RightHand", CFrame.Angles(math.rad(-8), 0, 0))

	local leftUpperLeg = addPose(
		lowerTorso,
		"LeftUpperLeg",
		CFrame.Angles(math.rad(38) - cycleAngle * 0.25, 0, math.rad(-6))
	)
	local leftLowerLeg = addPose(
		leftUpperLeg,
		"LeftLowerLeg",
		CFrame.Angles(math.rad(-35), 0, 0)
	)
	addPose(leftLowerLeg, "LeftFoot", CFrame.Angles(math.rad(12), 0, 0))

	local rightUpperLeg = addPose(
		lowerTorso,
		"RightUpperLeg",
		CFrame.Angles(math.rad(16) + cycleAngle * 0.25, 0, math.rad(6))
	)
	local rightLowerLeg = addPose(
		rightUpperLeg,
		"RightLowerLeg",
		CFrame.Angles(math.rad(-18), 0, 0)
	)
	addPose(rightLowerLeg, "RightFoot", CFrame.Angles(math.rad(8), 0, 0))
	return keyframe
end

function AssetFactory.createSlideSequence(): KeyframeSequence
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = "Slide"
	sequence.Loop = true
	sequence.Priority = Enum.AnimationPriority.Action
	pcall(function()
		sequence.AuthoredHipHeight = 2
	end)
	markOwned(sequence)

	createR15SlideKeyframe(0, -2.5, -3).Parent = sequence
	createR15SlideKeyframe(0.16, -0.8, 2).Parent = sequence
	createR15SlideKeyframe(0.32, 2.5, 3).Parent = sequence
	createR15SlideKeyframe(0.48, 0.8, -2).Parent = sequence
	createR15SlideKeyframe(0.64, -2.5, -3).Parent = sequence
	return sequence
end

local function createR6SlideKeyframe(
	time: number,
	swayDegrees: number,
	cycle: number
): Keyframe
	local sway = math.rad(swayDegrees)
	local cycleAngle = math.rad(cycle)
	local keyframe = Instance.new("Keyframe")
	keyframe.Name = string.format("R6Slide_%.2f", time)
	keyframe.Time = time

	local root = addPose(keyframe, "HumanoidRootPart", CFrame.identity)
	local torso = addPose(
		root,
		"Torso",
		CFrame.new(0, -0.42, 0.24)
			* CFrame.Angles(math.rad(-27), 0, sway)
	)
	addPose(torso, "Head", CFrame.Angles(math.rad(20), 0, -sway * 0.5))
	addPose(
		torso,
		"Left Arm",
		CFrame.Angles(math.rad(-38) + cycleAngle * 0.2, 0, math.rad(-24))
	)
	addPose(
		torso,
		"Right Arm",
		CFrame.Angles(math.rad(-38) - cycleAngle * 0.2, 0, math.rad(24))
	)
	addPose(
		torso,
		"Left Leg",
		CFrame.Angles(math.rad(24) - cycleAngle * 0.2, 0, math.rad(-6))
	)
	addPose(
		torso,
		"Right Leg",
		CFrame.Angles(math.rad(8) + cycleAngle * 0.2, 0, math.rad(6))
	)
	return keyframe
end

function AssetFactory.createSlideR6Sequence(): KeyframeSequence
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = "SlideR6"
	sequence.Loop = true
	sequence.Priority = Enum.AnimationPriority.Action
	pcall(function()
		sequence.AuthoredHipHeight = 0
	end)
	markOwned(sequence)

	createR6SlideKeyframe(0, -2.5, -3).Parent = sequence
	createR6SlideKeyframe(0.16, -0.8, 2).Parent = sequence
	createR6SlideKeyframe(0.32, 2.5, 3).Parent = sequence
	createR6SlideKeyframe(0.48, 0.8, -2).Parent = sequence
	createR6SlideKeyframe(0.64, -2.5, -3).Parent = sequence
	return sequence
end

local function createRuntimeAnimation(name: string): Animation
	local animation = Instance.new("Animation")
	animation.Name = name
	animation.AnimationId = ""
	markOwned(animation)
	return animation
end

function AssetFactory.createSlideRuntime(): Animation
	return createRuntimeAnimation("SlideRuntime")
end

function AssetFactory.createSlideRuntimeR6(): Animation
	return createRuntimeAnimation("SlideRuntimeR6")
end

function AssetFactory.createSlideDust(): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "SlideDust"
	emitter.Enabled = false
	emitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(109, 109, 109)),
	})
	emitter.LightEmission = 0
	emitter.LightInfluence = 1
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1, 0),
		NumberSequenceKeypoint.new(0.6, 4.75, 0),
		NumberSequenceKeypoint.new(1, 10, 0),
	})
	-- Built-in Roblox texture; no third-party texture asset is redistributed.
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.58, 0),
		NumberSequenceKeypoint.new(0.28, 0.93, 0),
		NumberSequenceKeypoint.new(1, 1, 0),
	})
	emitter.Lifetime = NumberRange.new(2, 3)
	emitter.Rate = 20
	emitter.Speed = NumberRange.new(5, 5)
	emitter.SpreadAngle = Vector2.new(1, 1)
	emitter.Rotation = NumberRange.new(0, 300)
	emitter.RotSpeed = NumberRange.new(10, 13)
	emitter.Acceleration = Vector3.new(0, 0.1, 0)
	emitter.Drag = 0
	emitter.LockedToPart = false
	emitter.VelocityInheritance = 0.5
	emitter.EmissionDirection = Enum.NormalId.Top
	markOwned(emitter)
	return emitter
end

return AssetFactory
