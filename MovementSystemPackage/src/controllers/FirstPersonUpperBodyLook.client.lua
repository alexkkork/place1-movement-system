local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer
local renderStepName = "Place1FirstPersonUpperBodyLook_" .. tostring(localPlayer.UserId)

local maximumPitchUp = math.rad(55)
local maximumPitchDown = math.rad(45)
local maximumYaw = math.rad(65)
local response = 13

local currentCharacter = nil
local humanoid = nil
local rootPart = nil
local neck = nil
local waist = nil
local rootJoint = nil
local originalC0 = {}
local smoothedPitch = 0
local smoothedYaw = 0
local characterGeneration = 0
local cleanedUp = false

local function restoreJoints()
	for joint, c0 in pairs(originalC0) do
		if joint.Parent then
			joint.C0 = c0
		end
	end
	table.clear(originalC0)
end

local function rememberJoint(joint)
	if joint and joint:IsA("Motor6D") and not originalC0[joint] then
		originalC0[joint] = joint.C0
	end
	return joint
end

local function findJoints(character)
	local torso = character:FindFirstChild("Torso")
	local upperTorso = character:FindFirstChild("UpperTorso")
	local lowerTorso = character:FindFirstChild("LowerTorso")
	local root = character:FindFirstChild("HumanoidRootPart")

	neck = rememberJoint((upperTorso and upperTorso:FindFirstChild("Neck")) or (torso and torso:FindFirstChild("Neck")))
	waist = rememberJoint(lowerTorso and lowerTorso:FindFirstChild("Waist"))
	rootJoint = rememberJoint(root and root:FindFirstChild("RootJoint"))
end

local function detachCharacter()
	restoreJoints()
	currentCharacter = nil
	humanoid = nil
	rootPart = nil
	neck = nil
	waist = nil
	rootJoint = nil
	smoothedPitch = 0
	smoothedYaw = 0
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
		findJoints(character)
	end)
end

local function isFirstPerson(camera, character)
	if localPlayer.CameraMode == Enum.CameraMode.LockFirstPerson then
		return true
	end

	local head = character:FindFirstChild("Head")
	return head and head:IsA("BasePart") and (camera.CFrame.Position - head.Position).Magnitude < 1.15
end

local function applyJoint(joint, pitch, yaw)
	local base = joint and originalC0[joint]
	if joint and joint.Parent and base then
		joint.C0 = base * CFrame.Angles(pitch, yaw, 0)
	end
end

local function updateUpperBody(deltaTime)
	local character = currentCharacter
	local camera = workspace.CurrentCamera
	local root = rootPart
	if not character or not character.Parent or not camera or not root or not root.Parent then
		return
	end

	if not neck or not neck.Parent then
		findJoints(character)
	end

	local targetPitch = 0
	local targetYaw = 0
	if humanoid and humanoid.Health > 0
		and camera.CameraType ~= Enum.CameraType.Scriptable
		and isFirstPerson(camera, character) then
		local localLook = root.CFrame:VectorToObjectSpace(camera.CFrame.LookVector)
		targetPitch = math.clamp(math.asin(math.clamp(localLook.Y, -1, 1)), -maximumPitchDown, maximumPitchUp)
		targetYaw = math.clamp(-math.atan2(localLook.X, -localLook.Z), -maximumYaw, maximumYaw)
	end

	local alpha = 1 - math.exp(-response * math.min(deltaTime, 0.1))
	smoothedPitch += (targetPitch - smoothedPitch) * alpha
	smoothedYaw += (targetYaw - smoothedYaw) * alpha

	if waist then
		applyJoint(neck, smoothedPitch * 0.72, smoothedYaw * 0.68)
		applyJoint(waist, smoothedPitch * 0.28, smoothedYaw * 0.32)
	elseif neck then
		applyJoint(neck, smoothedPitch * 0.88, smoothedYaw * 0.9)
		if rootJoint then
			local rootPitch = math.clamp(smoothedPitch * 0.12, -math.rad(5), math.rad(6))
			local rootYaw = math.clamp(smoothedYaw * 0.1, -math.rad(7), math.rad(7))
			applyJoint(rootJoint, rootPitch, rootYaw)
		end
	end
end

local function cleanup()
	if cleanedUp then
		return
	end
	cleanedUp = true
	characterGeneration += 1
	RunService:UnbindFromRenderStep(renderStepName)
	detachCharacter()
end

RunService:UnbindFromRenderStep(renderStepName)
RunService:BindToRenderStep(renderStepName, Enum.RenderPriority.Camera.Value + 11, updateUpperBody)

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
