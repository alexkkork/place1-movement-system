# Security

## Supported version

Security fixes are provided for the latest release.

## Report a vulnerability

Open a private GitHub security advisory for this repository. Do not include
secrets, private place files, authentication cookies, or unpublished assets in
a public issue.

## Distribution safety

- Download release artifacts only from this repository's GitHub Releases page.
- Verify `Place1MovementSystem.rbxm.sha256` before inserting the model.
- Inspect scripts before enabling `ReplaceExisting`.
- Never run a remote response through `loadstring`.
- Do not install the system through an exploit executor or injector.
- Use the package only in experiences you own or are authorized to edit.

The runtime movement model contains no HTTP calls, obfuscated code, numeric
`require` calls, DataStore access, remote telemetry, or secrets. The separate,
optional Studio version checker downloads JSON only and never evaluates it.

## Competitive games

The movement controller is client-authoritative. It is presentation and
locomotion code, not an anti-cheat system. Validate important speed, position,
traversal, combat, and scoring outcomes on the server.
