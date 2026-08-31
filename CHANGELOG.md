# Changelog

## 2.0.0 - 2026-08-30

- Added complete standard R6 and R15 support.
- Added rig-aware ground, slide, mantle, and wall-hop probes.
- Added sprinting, one-minute stamina, bunny hopping, steerable sliding,
  buffered landing slides, and boosted slide jumps.
- Tuned the arena profile to 44 sprint speed, 60 jump launch, 120 initial
  slide speed, 155 minimum slide-jump speed, and 105 gravity.
- Preserved slide-jump momentum through the opening airborne arc; the jump now
  launches faster than the current slide speed (normally 25%, capped at 220).
- Added first-person body visibility, upper-body camera tracking, head bob,
  camera lean, and a minimal stamina line.
- Kept the local R6/R15 torso and limbs visible while hiding only the local
  head, face, accessories, and root part.
- Added subtle procedural R6/R15 limb motion.
- Added original R6/R15 Studio slide sequences and a procedural R6 fallback.
- Reimplemented all six client controllers from the public feature
  specification for the MIT release.
- Added an idempotent, conflict-safe package bootstrap.
- Added MIT licensing, reproducible Rojo source, checksums, security guidance,
  update checking, and scoped uninstall tooling.
