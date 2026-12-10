# Testing Plan

## Automated baseline

The project uses Godot's built-in headless runner in Phase 00; no external test add-on is required.

```powershell
& '.\syntaxtiles\scripts\run-smoke.ps1'
```

The smoke test verifies pure navigation-state behavior and that the boot scene instantiates with its router. Run it after every change to the shell, startup scene, or navigation boundary.

## Later automated coverage

- Lesson schema parsing, migration, validation, and publish gates.
- Stage answer validation, accepted alternatives, immutable snapshots, duplicate submission protection, and score calculation.
- Justification retries, timeout/pause policy, one-time finalization, persistence recovery, and progression unlocks.
- Teacher edits invalidating annotations; import/export conflict and malformed-package behavior.

## Manual verification

- Portrait layouts at small and large target Android screen sizes; no clipped instructional text.
- Tap, drag, and accessible feedback paths; 48 dp touch-target review.
- Approved-art comparison against each relevant Stitch screen.
- Android install/offline/restart/background/device performance checks after toolchain setup.

Never record a manual or automated test as passed without the command, device, or evidence actually used.
