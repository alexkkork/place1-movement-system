--!strict
-- Runs once per client from ReplicatedStorage and installs the tested controller stack.

local Players = game:GetService("Players")

local PACKAGE_ID = "Place1MovementSystem"
local PACKAGE_VERSION = 2
local READY_TIMEOUT = 20

local CONTROLLERS = {
	"FirstPersonMovementController",
	"SlideMovementController",
	"ParkourTraversalController",
	"FirstPersonBodyVisibility",
	"FirstPersonUpperBodyLook",
	"ProceduralMovementController",
}

local root = script.Parent
if not root:IsA("Model") then
	warn("[Place1MovementSystem] ClientBootstrap must stay inside its package Model.")
	return
end

local deadline = os.clock() + READY_TIMEOUT
while root.Parent
	and root:GetAttribute("Ready") ~= true
	and root:GetAttribute("DisabledDuplicate") ~= true
	and os.clock() < deadline do
	task.wait(0.05)
end

if root:GetAttribute("DisabledDuplicate") == true then
	return
end

if root:GetAttribute("Ready") ~= true then
	warn("[Place1MovementSystem] Timed out waiting for server asset setup.")
	return
end

local templates = root:FindFirstChild("ClientControllers")
if not templates or not templates:IsA("Folder") then
	warn("[Place1MovementSystem] Missing ClientControllers payload.")
	return
end

local player = Players.LocalPlayer
if not player then
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	player = Players.LocalPlayer
end
if not player then
	warn("[Place1MovementSystem] LocalPlayer was unavailable.")
	return
end

local playerScripts = player:WaitForChild("PlayerScripts", 20)
if not playerScripts then
	warn("[Place1MovementSystem] PlayerScripts was unavailable.")
	return
end

local replaceValue = root:FindFirstChild("ReplaceExisting")
local replaceExisting = replaceValue ~= nil
	and replaceValue:IsA("BoolValue")
	and replaceValue.Value

-- Never install a partial movement stack around somebody else's same-name controller.
local conflicts = {}
for _, name in ipairs(CONTROLLERS) do
	local existing = playerScripts:FindFirstChild(name)
	if existing
		and existing:GetAttribute("MovementPackageId") ~= PACKAGE_ID
		and not replaceExisting then
		table.insert(conflicts, name)
	end
end

if #conflicts > 0 then
	warn(string.format(
		"[Place1MovementSystem] Existing controllers were left untouched (%s). Set ReplaceExisting=true on the package to replace them.",
		table.concat(conflicts, ", ")
	))
	return
end

local newlyInstalled = {}
for _, name in ipairs(CONTROLLERS) do
	local template = templates:FindFirstChild(name)
	if not template or not template:IsA("LocalScript") then
		warn("[Place1MovementSystem] Missing LocalScript payload: " .. name)
		for _, clone in ipairs(newlyInstalled) do
			clone:Destroy()
		end
		return
	end

	local existing = playerScripts:FindFirstChild(name)
	local alreadyCurrent = existing ~= nil
		and existing:IsA("LocalScript")
		and existing:GetAttribute("MovementPackageId") == PACKAGE_ID
		and existing:GetAttribute("MovementPackageVersion") == PACKAGE_VERSION

	if alreadyCurrent then
		existing.Enabled = true
	else
		if existing then
			existing:Destroy()
		end

		local clone = template:Clone()
		clone.Enabled = false
		clone:SetAttribute("MovementPackageId", PACKAGE_ID)
		clone:SetAttribute("MovementPackageVersion", PACKAGE_VERSION)
		clone.Parent = playerScripts
		table.insert(newlyInstalled, clone)
	end
end

-- Enable together after the entire payload exists, avoiding half-installed input bindings.
for _, clone in ipairs(newlyInstalled) do
	clone.Enabled = true
end

playerScripts:SetAttribute("MovementPackageId", PACKAGE_ID)
playerScripts:SetAttribute("MovementPackageVersion", PACKAGE_VERSION)
print("[Place1MovementSystem] Movement controllers ready for " .. player.Name .. ".")
