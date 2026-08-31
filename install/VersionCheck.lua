-- Paste into the Roblox Studio Command Bar in Edit mode.
-- Downloads JSON only; it never evaluates remote text.

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

assert(RunService:IsStudio(), "Run this only in Roblox Studio")
assert(not RunService:IsRunning(), "Stop the playtest before checking for updates")
assert(HttpService.HttpEnabled, "Enable HTTP Requests in Game Settings > Security")

local LOCAL_VERSION = "2.0.0"
local MANIFEST_URL =
	"https://raw.githubusercontent.com/alexkkork/place1-movement-system/main/manifest.json"

local ok, response = pcall(function()
	return HttpService:GetAsync(MANIFEST_URL, false)
end)
assert(ok, "Could not fetch the release manifest: " .. tostring(response))

local decodedOk, manifest = pcall(function()
	return HttpService:JSONDecode(response)
end)
assert(decodedOk and typeof(manifest) == "table", "The release manifest was not valid JSON")
assert(manifest.packageId == "Place1MovementSystem", "Unexpected package manifest")

if manifest.version == LOCAL_VERSION then
	print("[Place1MovementSystem] You have the latest version: " .. LOCAL_VERSION)
else
	warn(string.format(
		"[Place1MovementSystem] Installed %s; latest is %s. Download: %s",
		LOCAL_VERSION,
		tostring(manifest.version),
		tostring(manifest.release)
	))
end

return manifest
