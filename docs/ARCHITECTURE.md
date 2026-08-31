# Architecture

The distributed model is a self-contained runtime package:

```text
Place1MovementSystem
├── ServerInstaller        Script, RunContext.Server
├── ClientBootstrap        Script, RunContext.Client
├── AssetFactory           ModuleScript
├── ClientControllers      disabled LocalScript templates
├── ReplaceExisting        BoolValue, false by default
└── package metadata
```

At server startup, `ServerInstaller` moves the model to
`ReplicatedStorage`, creates package-owned animation/effect instances, and
sets `Ready=true`. The client bootstrap waits for readiness, preflights all
controller names, clones the complete controller set into `PlayerScripts`,
then enables the set together.

Ownership is recorded with:

```text
MovementPackageId = "Place1MovementSystem"
MovementPackageVersion = 2
```

Same-version owned objects are reused. Older owned objects can be replaced.
Unowned conflicts abort installation unless `ReplaceExisting=true`. No shared
folder is cleared recursively.

The movement controllers coordinate through character/player attributes rather
than remotes. That makes the package portable, but it also means competitive
games must perform their own server-side movement validation.
