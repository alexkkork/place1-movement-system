local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer
local renderStepName = "Place1FirstPersonBodyVisibility_" .. tostring(localPlayer.UserId)

local visibleBodyPartNames = {
	Torso = true,
	UpperTorso = true,
	LowerTorso = true,
	["Left Arm"] = true,
	["Right Arm"] = true,
	["Left Leg"] = true,
	["Right Leg"] = true,
	LeftUpperArm = true,
	LeftLowerArm = true,
	LeftHand = true,
	RightUpperArm = true,
	RightLowerArm = true,
	RightHand = true,
	LeftUpperLeg = true,
	LeftLowerLeg = true,
	LeftFoot = true,
	RightUpperLeg = true,
	RightLowerLeg = true,
	RightFoot = true,
}

local currentCharacter = nil
local currentRoot = nil
local descendantAddedConnection = nil
local trackedParts = {}
local trackedDecals = {}
local cleanedUp = false

local function restoreTrackedVisuals()
	for part, state in pairs(trackedParts) do
		if part.Parent then
			part.LocalTransparencyModifier = state.original
		end
	end
	table.clear(trackedParts)

	for decal, originalTransparency in pairs(trackedDecals) do
		if decal.Parent then
			decal.Transparency = originalTransparency
		end
	end
	table.clear(trackedDecals)
end

local function classifyPart(part)
	if part.Name == "Head" or part.Name == "HumanoidRootPart" then
		return "hidden"
	end

	if string.find(string.lower(part.Name), "neck", 1, true) then
		return "hidden"
	end

	if part:FindFirstAncestorWhichIsA("Accessory") then
		return "hidden"
	end

	if visibleBodyPartNames[part.Name] then
		return "body"
	end

	return nil
end

local function trackPart(descendant)
	if descendant:IsA("Decal") then
		if trackedDecals[descendant] == nil then
			local owningPart = descendant:FindFirstAncestorWhichIsA("BasePart")
			if owningPart and (owningPart.Name == "Head" or owningPart:FindFirstAncestorWhichIsA("Accessory")) then
				trackedDecals[descendant] = descendant.Transparency
			end
		end
		return
	end

	if not descendant:IsA("BasePart") or trackedParts[descendant] then
		return
	end

	local classification = classifyPart(descendant)
	if classification then
		trackedParts[descendant] = {
			original = descendant.LocalTransparencyModifier,
			classification = classification,
		}
	end
end

local function detachCharacter()
	if descendantAddedConnection then
		descendantAddedConnection:Disconnect()
		descendantAddedConnection = nil
	end

	restoreTrackedVisuals()
	currentCharacter = nil
	currentRoot = nil
end

local function attachCharacter(character)
	detachCharacter()
	currentCharacter = character
	currentRoot = character:FindFirstChild("HumanoidRootPart")

	for _, descendant in ipairs(character:GetDescendants()) do
		trackPart(descendant)
	end

	descendantAddedConnection = character.DescendantAdded:Connect(function(descendant)
		trackPart(descendant)
		if descendant.Name == "HumanoidRootPart" and descendant:IsA("BasePart") then
			currentRoot = descendant
		end
	end)
end

local function isFirstPerson(camera, character)
	if localPlayer.CameraMode == Enum.CameraMode.LockFirstPerson then
		return true
	end

	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		return (camera.CFrame.Position - head.Position).Magnitude < 1.1
	end

	return (camera.CFrame.Position - camera.Focus.Position).Magnitude < 1
end

local function updateVisibility()
	local character = currentCharacter
	local camera = workspace.CurrentCamera
	if not character or not character.Parent or not camera then
		return
	end

	local firstPerson = camera.CameraType ~= Enum.CameraType.Scriptable
		and isFirstPerson(camera, character)
	for part, state in pairs(trackedParts) do
		if part.Parent then
			if firstPerson then
				part.LocalTransparencyModifier = state.classification == "hidden" and 1 or 0
			else
				part.LocalTransparencyModifier = state.original
			end
		else
			trackedParts[part] = nil
		end
	end

	for decal, originalTransparency in pairs(trackedDecals) do
		if decal.Parent then
			decal.Transparency = firstPerson and 1 or originalTransparency
		else
			trackedDecals[decal] = nil
		end
	end

	if firstPerson then
		local root = currentRoot
		if not root or not root.Parent then
			root = character:FindFirstChild("HumanoidRootPart")
			currentRoot = root
		end

		if root and root:IsA("BasePart") then
			local lookingDown = math.clamp(-camera.CFrame.LookVector.Y, 0, 1)
			local forwardDistance = 0.2 - lookingDown * 0.1
			local worldOffset = root.CFrame.LookVector * forwardDistance + Vector3.new(0, 0.08, 0)
			camera.CFrame = camera.CFrame + worldOffset
			camera.Focus = camera.Focus + worldOffset
		end
	end
end

local function cleanup()
	if cleanedUp then
		return
	end
	cleanedUp = true
	RunService:UnbindFromRenderStep(renderStepName)
	detachCharacter()
end

RunService:UnbindFromRenderStep(renderStepName)
RunService:BindToRenderStep(renderStepName, Enum.RenderPriority.Camera.Value + 10, updateVisibility)

localPlayer.CharacterAdded:Connect(attachCharacter)
localPlayer.CharacterRemoving:Connect(function(character)
	if character == currentCharacter then
		detachCharacter()
	end
end)

if localPlayer.Character then
	attachCharacter(localPlayer.Character)
end

script.Destroying:Connect(cleanup)
