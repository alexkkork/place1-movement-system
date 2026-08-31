# Place1 Movement System package

See the repository's root `README.md` for controls, security notes, published
animation setup, release downloads, and checksum verification.

Build the reusable Roblox model:

```sh
rojo build default.project.json -o ../Place1MovementSystem.rbxm
```

Drop the resulting model into `Workspace` or `ReplicatedStorage`, then press Play.
It installs the six tested Place1 movement controllers and their required slide
animation/dust assets. Both R6 and R15 are supported.

The package includes separate Studio slide sequences for each rig. R6 also has a
procedural Motor6D slide-pose fallback for published games. For uploaded animation
tracks, set `SlideRuntime.AnimationId` for R15 and
`SlideRuntimeR6.AnimationId` for R6.

The installer is idempotent and does not overwrite unowned same-name objects by
default. Set the model's `ReplaceExisting` BoolValue to true only when replacement
is intentional.
