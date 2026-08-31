-- Paste into the Roblox Studio Command Bar in Edit mode.
-- Removes only known objects carrying this package's ownership attribute.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

assert(RunService:IsStudio(), "Run this only in Roblox Studio")
assert(not RunService:IsRunning(), "Stop the playtest before uninstalling")

local PACKAGE_ID = "Place1MovementSystem"
local removed = {}

local function removeOwned(instance, expectedClass)
	if instance
		and instance.ClassName == expectedClass
		and instance:GetAttribute("MovementPackageId") == PACKAGE_ID then
		table.insert(removed, instance:GetFullName())
		instance:Destroy()
	end
end

for _, parent in {Workspace, ReplicatedStorage} do
	for _, child in parent:GetChildren() do
		if child:IsA("Model")
			and child:GetAttribute("MovementPackageId") == PACKAGE_ID then
			table.insert(removed, child:GetFullName())
			child:Destroy()
		end
	end
end

local animationAssets = ReplicatedStorage:FindFirstChild("AnimationAssets")
local movementAnimations = animationAssets and animationAssets:FindFirstChild("Movement")
if movementAnimations then
	removeOwned(movementAnimations:FindFirstChild("Slide"), "KeyframeSequence")
	removeOwned(movementAnimations:FindFirstChild("SlideR6"), "KeyframeSequence")
	removeOwned(movementAnimations:FindFirstChild("SlideRuntime"), "Animation")
	removeOwned(movementAnimations:FindFirstChild("SlideRuntimeR6"), "Animation")
end

local movementAssets = ReplicatedStorage:FindFirstChild("MovementAssets")
if movementAssets then
	removeOwned(movementAssets:FindFirstChild("SlideDust"), "ParticleEmitter")
end

local controllerNames = {
	"FirstPersonMovementController",
	"SlideMovementController",
	"ParkourTraversalController",
	"FirstPersonBodyVisibility",
	"FirstPersonUpperBodyLook",
	"ProceduralMovementController",
}
local starterScripts = StarterPlayer.StarterPlayerScripts
for _, name in controllerNames do
	removeOwned(starterScripts:FindFirstChild(name), "LocalScript")
end

ChangeHistoryService:SetWaypoint("Uninstall Place1 Movement System")
print(string.format(
	"[Place1MovementSystem] Removed %d package-owned objects.",
	#removed
))
return removed
