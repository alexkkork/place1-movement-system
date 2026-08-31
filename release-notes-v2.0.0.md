# Place1 Movement System v2.0.0

First public dual-rig release.

## Highlights

- Complete standard R6 and R15 support
- Sprinting, one-minute stamina, bunny hopping, air control, sliding, slide
  jumping, buffered landing slides, mantling, and wall hopping
- Fast arena tuning: 44 sprint, 60 jump launch, 120 initial slide, 155 minimum
  slide-jump launch, and 105 gravity
- Slide jumps carry their horizontal momentum into the airborne arc and launch
  faster than the current slide speed (normally 25%, capped at 220)
- First-person body/camera presentation and procedural limb motion
- Visible local R6/R15 torso and limbs with the local head/face hidden
- Original R6/R15 Studio slide sequences
- Procedural R6 published-game slide fallback
- Duplicate-safe automatic installation
- Reproducible Rojo source and MIT license

## Known limitations

- Forces first-person camera mode
- No touch controls yet
- R15 needs an uploaded animation ID for its authored slide pose in published
  games; movement and dust still work without it
- Standard R6/R15 only; custom rigs are unsupported
- Client-authoritative movement requires server validation in competitive games
