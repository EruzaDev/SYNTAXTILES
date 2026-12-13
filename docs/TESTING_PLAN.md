# Testing Plan

## Automated baseline

The project uses Godot's built-in headless runner in Phase 00; no external test add-on is required.

```powershell
& '.\syntaxtiles\scripts\run-smoke.ps1'
& '.\syntaxtiles\scripts\run-tests.ps1'
python -m unittest discover -s syntaxtiles/tests -p test_source_drafts.py -v
```

The smoke test verifies pure navigation-state behavior and that the boot scene instantiates with its router. Run it after every change to the shell, startup scene, or navigation boundary.

Phase 03's `Phase03Test.gd` exercises the Stage 1 development preview using synthetic mouse events: valid and invalid drops, original/corrected answers, required justification retries, duplicate/stale input, stage locking, scoring overrides and timeout. These checks do not establish physical mouse or Android touch behavior. Run `res://tools/preview/Stage1Preview.tscn` with Godot to perform interactive acceptance and compare Stage 1 and the justification dialog against Stitch. Capture-based checks have covered 320×568 and 390×844, but text wrapping, scrolling, gesture handling, and visual fidelity still need a human device review.

`Phase04Test.gd` covers stable token selection, contiguous and linked segments, scope restrictions, overlaps, repeated labels, move/remove/undo/reset, approved alternatives and partial accuracy, synthetic mouse and touch interruption, no correctness before submission, justification gating and Stage 3 entry, long-content scrolling, and debug-menu navigation. These checks do not substitute for Android gestures or a real desktop mouse test.

`Phase05Test.gd` covers the complete three-stage round, synthetic Stage 3 mouse drag, mandatory justification retry, a frozen countdown and elapsed time during final review (including success-feedback delay and persistence), expiry before the final justification, scoring overrides, duplicate finalization, saved progress, persistent unlocks, timeout races, review/retry, background and manual pause, and unique preview retries. `tools/preview/CaptureStage3.gd` renders Stage 3, review and results at 320×568 and 390×844. Captures are not physical input or Android acceptance tests.

`Phase06Test.gd` covers the publication gate, synthetic approval metadata in an isolated test store, lesson selection, settings reload, stable-ID progress, score-gated unlock/replay, multi-exercise progression, extensible maps, level previews, modal navigation, synthetic Android-back actions, timeout, and tutorial drag/tap interactions. `tools/preview/CaptureStudent.gd` renders student screens and overlays at 320×568 and 390×844; no capture is evidence of physical-device or adviser acceptance.

`JustificationShuffleTest.gd` checks that the authored correct choice appears at A, B, and C across seeded shuffles, that grading uses unchanged IDs, and that retries retain their order. `BusinessLessonsTest.gd` checks four five-level draft packages, source review flags, the split `ex-07` verb, selectable nested scopes, all 20 draft rounds through the domain, debug Start Game, isolated saves, and publication rejection. Python source tests verify the source wording and analysis paragraphs against the registered document. These checks do not substitute for adviser approval or an interactive playthrough of every sentence.

Phase 06.5 adds `tests/VisualLayoutTest.gd` to the suite. It checks primary controls, tile/socket separation, Stage 1 and Stage 3 non-scrolling sentence-board and caption containment, all 20 source sentences at 320×568, long and unbroken text, the large-text preference, and scrollable long justification text across six portrait sizes through 412×915. `Phase05Test.gd` and `Phase06Test.gd` cover badge awards, persistence, recovery, replay and lesson extension. `tools/visual/CaptureVisual.gd` renders before/after states; `render_stitch_cdp.cjs` renders the original HTML with Chrome device metrics and records broken image dependencies. Captures and checks do not prove pixel fidelity or device acceptance.

## Later automated coverage

- T17 corpus parity: exactly 20 unique exercise IDs, four topics of five, 5/4/4/7 source structures, and exact source sentence wording; verify all source analyses survive ingestion with provenance.
- T18 complex annotations: `ex-07` and `ex-10` discontinuous verb segments, `ex-19` nested scopes and overlaps, repeated words/roles, modifiers and ambiguous labels retain scope without forced mappings or unintended token expansion.
- T19 publication gate: unsupported schemas, invalid/overlapping range segments, invalid references, stale text, unresolved labels, absent approval, or any missing stage justification block publication; editable drafts retain diagnostics.
- T20 after content approval: play all 20 exercises through each stage and justification, correct/incorrect paths, review, score, restart and lesson switching. Record build, tester/date, device, observed result and defects.
- Verify 60 distinct exercise/stage review records and that edits invalidate relevant approvals; ensure approved alternatives alone are accepted. Validate source archive hash and deterministic IDs across repeated ingestion.
- Lesson schema parsing, migration, validation, and publish gates.
- Stage answer validation, accepted alternatives, immutable snapshots, duplicate submission protection, and score calculation.
- Justification retries, timeout/pause policy, one-time finalization, persistence recovery, and progression unlocks.
- Teacher edits invalidating annotations; import/export conflict and malformed-package behavior.

## Manual verification

- Portrait layouts at small and large target Android screen sizes; no clipped instructional text.
- Exercise long and nested sentences on small screens with wrapping, scrolling, scope selection, and linked discontinuous segments.
- Tap, drag, and accessible feedback paths; 48 dp touch-target review.
- Approved-art comparison against each relevant Stitch screen.
- Android install/offline/restart/background/device performance checks after toolchain setup.
- Confirm on desktop and Android that the timer stops on Final Review, stays stopped while the app is backgrounded, and saved elapsed time excludes review time.
- Listen for the loss and finish result sounds with SFX enabled, disabled, and volume adjusted on desktop and Android; check tile fit with touch and mouse at Stage 1 and Stage 3 sockets.
- Check that fitted long sentences remain legible on physical Android devices and that earned and locked badge art and criteria are readable.

Never record a manual or automated test as passed without the command, device, or evidence actually used.
