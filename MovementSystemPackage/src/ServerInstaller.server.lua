--!strict
-- Self-installs the shared assets and exposes the client bootstrap from ReplicatedStorage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local PACKAGE_ID = "Place1MovementSystem"
local PACKAGE_VERSION = 2
local SERVER_MARKER_NAME = "__Place1MovementSystemRuntime"

local root = script.Parent
if not root:IsA("Model") then
	warn("[Place1MovementSystem] The installer must stay inside its package Model.")
	return
end

root:SetAttribute("Ready", false)

local existingMarker = ServerStorage:FindFirstChild(SERVER_MARKER_NAME)
if existingMarker then
	root:SetAttribute("DisabledDuplicate", true)
	warn("[Place1MovementSystem] A runtime copy is already active; this duplicate was ignored.")
	return
end

local marker = Instance.new("ObjectValue")
marker.Name = SERVER_MARKER_NAME
marker.Value = root
marker.Parent = ServerStorage

local function releaseMarkerAfterFailure()
	if marker.Parent then
		marker:Destroy()
	end
end

-- Explicit RunContext scripts can run from ReplicatedStorage. Moving the package here
-- lets the ClientBootstrap run for every current and future client.
if root.Parent ~= ReplicatedStorage then
	root.Parent = ReplicatedStorage
end

local replaceValue = root:FindFirstChild("ReplaceExisting")
local replaceExisting = replaceValue ~= nil
	and replaceValue:IsA("BoolValue")
	and replaceValue.Value

local function markOwned(instance: Instance)
	instance:SetAttribute("MovementPackageId", PACKAGE_ID)
	instance:SetAttribute("MovementPackageVersion", PACKAGE_VERSION)
end

local function ensureFolder(parent: Instance, name: string): Folder
	local existing = parent:FindFirstChild(name)
	if existing then
		if existing:IsA("Folder") then
			return existing
		end
		if not replaceExisting then
			error(string.format(
				"[Place1MovementSystem] %s.%s exists but is not a Folder. Set ReplaceExisting=true to replace it.",
				parent:GetFullName(),
				name
			))
		end
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = name
	markOwned(folder)
	folder.Parent = parent
	return folder
end

local function installAsset(parent: Instance, name: string, createAsset: () -> Instance)
	local existing = parent:FindFirstChild(name)
	if existing then
		local owner = existing:GetAttribute("MovementPackageId")
		local version = existing:GetAttribute("MovementPackageVersion")
		if owner == PACKAGE_ID and version == PACKAGE_VERSION then
			return
		end

		if owner ~= PACKAGE_ID and not replaceExisting then
			error(string.format(
				"[Place1MovementSystem] Unowned asset conflict at %s. It was left untouched; set ReplaceExisting=true to replace it.",
				existing:GetFullName()
			))
		end
		existing:Destroy()
	end

	local asset = createAsset()
	asset.Name = name
	markOwned(asset)
	asset.Parent = parent
end

local factoryModule = root:FindFirstChild("AssetFactory")
if not factoryModule or not factoryModule:IsA("ModuleScript") then
	root:SetAttribute("InstallError", "Missing AssetFactory")
	releaseMarkerAfterFailure()
	warn("[Place1MovementSystem] Missing AssetFactory ModuleScript.")
	return
end

local okFactory, factoryOrError = pcall(require, factoryModule)
if not okFactory then
	root:SetAttribute("InstallError", tostring(factoryOrError))
	releaseMarkerAfterFailure()
	warn("[Place1MovementSystem] AssetFactory failed: " .. tostring(factoryOrError))
	return
end

local factory = factoryOrError
local okInstall, installError = pcall(function()
	local animationAssets = ensureFolder(ReplicatedStorage, "AnimationAssets")
	local movementAnimations = ensureFolder(animationAssets, "Movement")
	installAsset(movementAnimations, "Slide", factory.createSlideSequence)
	installAsset(movementAnimations, "SlideRuntime", factory.createSlideRuntime)
	installAsset(movementAnimations, "SlideR6", factory.createSlideR6Sequence)
	installAsset(movementAnimations, "SlideRuntimeR6", factory.createSlideRuntimeR6)

	local movementAssets = ensureFolder(ReplicatedStorage, "MovementAssets")
	installAsset(movementAssets, "SlideDust", factory.createSlideDust)
end)

if not okInstall then
	root:SetAttribute("InstallError", tostring(installError))
	releaseMarkerAfterFailure()
	warn("[Place1MovementSystem] Asset setup failed: " .. tostring(installError))
	return
end

root:SetAttribute("InstalledVersion", PACKAGE_VERSION)
root:SetAttribute("InstallError", nil)
root:SetAttribute("Ready", true)
print("[Place1MovementSystem] Assets ready; client movement bootstrap enabled.")
