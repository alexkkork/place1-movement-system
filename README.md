# Place1 Movement System

[![MIT License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![R6 + R15](https://img.shields.io/badge/Roblox-R6%20%2B%20R15-red.svg)](https://create.roblox.com/)

A drop-in first-person movement package for standard Roblox R6 and R15
characters. It includes sprinting, approximately one minute of stamina, bunny
hopping, fast steerable slides, slide jumps, mantling, wall hops, procedural
body movement, first-person body visibility, head bob, camera lean, FOV effects,
and a minimal stamina line.

## Download

Download the model and checksum from the
[latest GitHub release](https://github.com/alexkkork/place1-movement-system/releases/latest).

1. Verify the checksum.
2. In Roblox Studio, insert `Place1MovementSystem.rbxm` into `Workspace` or
   `ReplicatedStorage`.
3. Leave the model intact and press Play.

The package creates its shared animation/effect assets and installs six client
controllers automatically. It is duplicate-safe and will not overwrite
same-name objects it does not own. If you intentionally want to replace an older
movement stack, set the model's `ReplaceExisting` BoolValue to `true`.

## Safe download function

This shell function downloads and verifies the release without executing remote
code:

```sh
download_place1_movement() {
  version="${1:-v2.0.0}"
  base="https://github.com/alexkkork/place1-movement-system/releases/download/$version"

  curl --fail --location --output Place1MovementSystem.rbxm \
    "$base/Place1MovementSystem.rbxm"
  curl --fail --location --output Place1MovementSystem.rbxm.sha256 \
    "$base/Place1MovementSystem.rbxm.sha256"

  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum -c Place1MovementSystem.rbxm.sha256
  else
    shasum -a 256 -c Place1MovementSystem.rbxm.sha256
  fi
}
```

A ready-to-run copy is available at [scripts/download.sh](scripts/download.sh).

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Sprint | Hold Left/Right Shift | L3 |
| Slide | C | B |
| Jump / auto bunny hop | Space | A |
| Slide jump | Space while sliding | A while sliding |
| Queue landing slide | C while airborne | B while airborne |
| Mantle | Jump toward an eligible ledge | A |
| Wall hop | Jump beside an eligible wall | A |

Touch controls are not included yet.

## Features

- Standard R6 and R15 support
- 44-stud sprint and approximately one minute of continuous stamina
- Momentum-preserving bunny hops and responsive air control
- 120-stud initial slide with steering, landing-slide buffering, and
  momentum-preserving slide jumps that launch at least slightly faster
- Automatic mantling and up to two deliberate wall hops per airtime
- First-person body visibility, upper-body look, head bob, lean, and FOV motion
- Subtle procedural R6/R15 limb motion
- Original R6 and R15 Studio slide sequences
- Procedural R6 slide-pose fallback for published games
- Keyboard and gamepad bindings
- Conflict-safe, idempotent package bootstrap

This package intentionally locks the local player to first person and sets local
workspace gravity to 105 for a quicker jump arc.

## Build from source

Install [Rojo](https://rojo.space/) and run:

```sh
git clone https://github.com/alexkkork/place1-movement-system.git
cd place1-movement-system/MovementSystemPackage
rojo build default.project.json -o ../Place1MovementSystem.rbxm
```

All Luau source is under [MovementSystemPackage/src](MovementSystemPackage/src).

## Studio utilities

- [VersionCheck.lua](install/VersionCheck.lua) checks the public JSON manifest
  and prints update information. It never evaluates downloaded text.
- [Uninstall.lua](install/Uninstall.lua) removes only package-owned, known
  objects and creates a Studio undo waypoint.

GitHub cannot be used as a live `.rbxm` loader: Roblox has no normal runtime API
that deserializes remote model bytes. Executor/injector installation and
`loadstring(HttpService:GetAsync(...))` are intentionally unsupported. Use
Studio, Rojo, or a future verified Creator Store package in an experience you
own.

## Published animation setup

Studio temporarily registers the included `Slide` and `SlideR6`
KeyframeSequences. For a published R15 animation track, upload the sequence
under the same owner or group as the experience and set
`ReplicatedStorage.AnimationAssets.Movement.SlideRuntime.AnimationId`.

R6 can use the built-in procedural fallback without an uploaded animation.
Optionally upload its sequence and set `SlideRuntimeR6.AnimationId`.

## Parkour surface controls

Mantling and wall hopping use anchored, collidable parts. Add one of these
Boolean attributes to a part or ancestor to opt out:

- `NoParkour`
- `NoClimb`
- `NoMantle`
- `NoWallHop`

## Competitive-game security

Movement is client-driven and is not an anti-cheat system. Competitive
experiences should validate important speed, traversal, position, and hit
outcomes on the server.

## License

Released under the [MIT License](LICENSE). Roblox and Roblox Studio are
trademarks of Roblox Corporation; this project is not affiliated with Roblox.
