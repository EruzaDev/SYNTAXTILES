# Development Status

## Teacher Mode panel linked to SYNTAXTILES Lesson Maker website (v1.1.5)

Updated `NAV.Route.TEACHER_MODE` in `syntaxtiles/src/ui/ScreenRouter.gd` (`_teacher_mode()`) to replace the placeholder text with a direct link to the SYNTAXTILES Lesson Maker website (`CURATED.get_server_url()` / `https://syntaxtiles-lesson-maker.onrender.com`), including an **Open Lesson Maker Website** button (`OS.shell_open`) and a **Copy Website Link** button.

Verification (Godot 4.6.stable Linux): `HeadlessSmokeTest.gd` (PASS) and `DownloadedClassicLessonTest.gd` (19/19). Physical Android, Windows, and Linux browser-launch verification remains pending.

## Android mobile connectivity fix (`INTERNET` permission & HTTP retry/diagnostics)

Fixed the Android mobile issue where Lessons Corner and private-lesson unlock reported `"Could not reach SYNTAXTILES website"` on device. Inspecting the previously exported APK (`builds/v1.1.3/SYNTAXTILES.apk`) showed `AndroidManifest.xml` only requested `android.permission.VIBRATE` (and `DUMP`) without `android.permission.INTERNET`, causing all Android `HTTPRequest` calls to fail immediately with `HTTP 0`. Enabled `permissions/internet=true` and `permissions/access_network_state=true` in `syntaxtiles/export_presets.cfg`, added `_http_failure_reason(res, code)` in `syntaxtiles/src/ui/ScreenRouter.gd` so non-HTTP transport errors report actionable causes instead of `HTTP 0`, and added automatic cold-start retry to `_fetch_unlock_lesson()` to match `_fetch_public_lessons()`.

Verification (Godot 4.6.stable Linux): `HeadlessSmokeTest.gd` (PASS), `DownloadedClassicLessonTest.gd` (19/19 checks passed), and debug Android APK export (`syntaxtiles/build/android/SYNTAXTILES.apk`) succeeded, signed/verified cleanly, and confirmed `android.permission.INTERNET` and `android.permission.ACCESS_NETWORK_STATE` in `AndroidManifest.xml`. Physical Android device verification of syncing Lessons Corner and unlocking a private lesson with the rebuilt APK remains pending.

## Downloadable classic `sentences.docx` lesson on Lesson Maker API

Uploaded the 20-level Business Letters corpus from `docs/content/source/sentences.docx` (`lesson-business-letters-docx`, combining Request 1–5, Inquiry 6–10, Complaint 11–15, and Application 16–20 in source order with `source_sha256: a9dbc420df85af84c18e8cba40feb1871b39687acc2de090ae6b1316e2c3940c` and `format: "syntaxtiles_classic_lesson"`) to `https://syntaxtiles-lesson-maker.onrender.com` as a public downloadable lesson (`GET /api/lessons?scope=public`). Updated `CuratedLessonStore.gd`, `AdventureMap.gd`, and `Boot.gd` so downloaded classic-format lessons preserve their full 3-stage SYNTAXTILES schema, open on the default 30-level Emerald Meadows map (20 playable levels + 10 upcoming slots), and launch the default `GameplayBoard` UI (Stage 1 Clauses, Stage 2 S/V/O/C/A Components, Stage 3 Sentence Structures, Justification Dialog, Final Review, and Results) rather than `CuratedGameplayBoard`.

Verification (Godot 4.6.stable Linux & live API): `GET /api/lessons?scope=public` returned `lesson-business-letters-docx` with 100% level/exercise parity against `docs/content/source/sentences.docx`; `python3 -m unittest discover -s syntaxtiles/tests -p 'test_*.py' -v` passed 5/5 tests; `DownloadedClassicLessonTest.gd` passed 19/19 checks; `HeadlessSmokeTest.gd` (PASS), `Phase01Test.gd` (38/38), `Phase02Test.gd` (44/44), `Phase03Test.gd` (21/21), `Phase04Test.gd` (54/54), `Phase05Test.gd` (57/57), `Phase06Test.gd` (61/61), and `JustificationShuffleTest.gd` (124/124) all passed. `BusinessLessonsTest.gd` reported 1 pre-existing failure (`lesson selection displays one business-letter choice`) from the earlier Lessons Corner UI change. Manual desktop and physical Android verification of downloading from Lessons Corner, selecting in Start Game, and playing through levels remains pending; the 20 exercises and 60 justifications remain unapproved drafts pending adviser review.

## Continuous business-letter draft lesson

The debug catalog now combines the four existing topic packages into a single 20-level Business Letters choice, ordered Request (1–5), Inquiry (6–10), Complaint (11–15), and Application (16–20). The existing map renders all 20 real levels; positions 21–30 report that their content is coming soon. The results screen can advance across topic boundaries, and level 20 has no nonexistent next level. Original sentence, level, and exercise IDs and draft review flags are retained. The one-time migration copies legacy per-topic progress into the new lesson ID while keeping old saves and immutable attempt history. Topic-completion awards are not presented as completion of the combined lesson. Approved custom lessons are unaffected.

Verification on Windows with Godot 4.6: `syntaxtiles/scripts/run-tests.ps1` passed smoke, Phase 01 (38), Phase 02 (44), Phase 03 (21), Phase 04 (54), Phase 05 (57), Phase 06 (61), justification shuffle (124), business drafts (96), and visual layout (356) checks. The business-draft checks include the lesson selector, 30 map positions, future-level message, progression and next-level behavior at each topic boundary, migration, and reload. `python -m unittest discover -s syntaxtiles/tests -p 'test_*.py' -v` passed five tests. These are automated checks; hands-on desktop and physical Android verification of the updated map are still needed. The 20 exercises and 60 questions remain unapproved drafts, and positions 21–30 have no exercises.

## Business-letter draft Start Game and randomized justification choices

On `feat/business-lessons-justification`, every justification shuffles its choice order on opening while preserving the authored choice IDs, correct key, and retry order. Four five-level packages preserve all 20 client sentences and original analysis paragraphs; they contain 60 existing draft justification questions. The `ex-07` verb is restored as the discontinuous source ranges for “Could … provide.” The `ex-02` and `ex-15` `O/Complement` labels remain flagged as unresolved draft candidates, and every exercise retains an adviser review issue. Other omitted nested and modifier annotations are explicitly listed in the affected drafts.

The user clarified that no one has approved the keys or questions. A non-headless debug build with no approved content therefore opens the clearly labeled drafts directly from Start Game using `user://business_letter_draft`; it does not migrate or overwrite the older `user://student_demo` progress. Settings no longer displays the preview/Explore buttons. Published gameplay still rejects all four drafts pending genuine adviser review and approval. Stage 2 exposes the scope selector when a sentence has multiple scopes, including overlapping nested clauses.

Verification on Windows with Godot 4.6: `syntaxtiles/scripts/run-tests.ps1` passed smoke, Phase 01 (38), Phase 02 (44), Phase 03 (21), Phase 04 (54), Phase 05 (57), Phase 06 (61), justification shuffle (124), business drafts (89), and visual layout (356) checks. Five Python tests passed with `python -m unittest discover -s syntaxtiles/tests -p 'test_*.py' -v`. Windows OpenGL captures verified Start Game opening `ex-01`, different correct letters, and a visible nested-clause selector. Domain tests traverse all 20 candidate rounds, but do not establish academic correctness or replace a full manual/physical-device playthrough. No physical Android verification was performed.

## Fitted sentences and provisional progress badges

On `feat/non-scrolling-sentences-badges`, Stage 1 and Stage 3 show the whole sentence without scrolling. The board adjusts text size and line spacing to the available parchment and respects the large-text preference when space permits. The selected provisional badge rules award First Steps on first level completion, Lesson Complete on completing every level in a lesson, and Level Master on earning three stars on every exercise in a level. Supplied badge icons appear on Progress & Badges and newly earned icons on Results. Badge IDs are persisted per lesson with progress and survive replay, recovery and lesson extensions; old progress can derive badges. Rules in `data/rewards/badges.json` are provisional and do not imply client/adviser approval.

Verification on Windows with Godot 4.6: `syntaxtiles/scripts/run-tests.ps1` passed smoke, Phase 01 (38), Phase 02 (44), Phase 03 (21), Phase 04 (54), Phase 05 (57), Phase 06 (61), and visual layout (356) checks. The layout checks include all 20 source sentences at 320×568. Four Python tests passed with `python -m unittest discover -s syntaxtiles/tests -p 'test_*.py' -v`. Actual Windows OpenGL renders of sentences and badges at 320×568 and 390×844 were inspected. No physical Android test was performed; long sentences can become very small on small screens and require device readability review. An earlier visual test crashed when the host ran out of virtual memory; the full suite passed after memory became available.

## Stage 1 and Stage 3 sentence containment

On `fix/stage-text-containment`, the shared sentence board keeps its scrollable text within the parchment at both stages, displays whole lines at rest, and wraps long unbroken words. The board adapts to the large-text setting; long sentences retain a scrollbar and can be read through the last line. Stage-progress captions and drop prompts also fit their frames at tested sizes. No sentence wording or answer keys were changed.

Verification on Windows with Godot 4.6: `syntaxtiles/scripts/run-tests.ps1` passed smoke, Phase 01 (38), Phase 02 (44), Phase 03 (21), Phase 04 (54), Phase 05 (54), Phase 06 (46), and visual layout (339) checks. Four Python tests passed with `python -m unittest discover -s syntaxtiles/tests -p 'test_*.py' -v`. Actual OpenGL renders using unapproved source draft sentences were inspected for both stages at 320×568 and 390×844; desktop and physical Android touch scrolling remain to be checked manually.

## Result sounds and tile socket alignment

On `fix/results-sfx-tile-alignment`, the user-supplied loss/retry and finish MP3s are requested once for timeout/failed and passing/next-level-eligible outcomes respectively, through the existing SFX settings. Stage 1 and Stage 3 placed tiles and magnetic previews share the socket inset; Stage 3's frame matches the structure tiles' proportions. The two supplied audio files are copied unchanged and their release provenance remains undocumented.

Verification on Windows with Godot 4.6: `syntaxtiles/scripts/run-tests.ps1` passed smoke, Phase 01 (38), Phase 02 (44), Phase 03 (21), Phase 04 (54), Phase 05 (54), Phase 06 (46), and visual layout (252) checks. The expanded `VisualLayoutTest.gd` was then rerun separately with all seven Stage 1/3 tile artworks: 282 checks passed. Four Python tests passed with `python -m unittest discover -s syntaxtiles/tests -p 'test_*.py' -v`. Actual OpenGL captures of placed Stage 1 and Stage 3 tiles at 320×568 and 390×844 were inspected. Sound playback/mute behavior requires listening on desktop and physical Android; physical touch and audio testing were not performed.

## Final Review countdown

On `fix/stop-timer-final-review`, a correctly submitted Stage 3 justification freezes the authoritative countdown before success feedback and Final Review. The displayed remaining time and saved attempt duration exclude review time; expiry still takes precedence if the justification arrives too late. Check Answers remains responsible for finalizing the attempt once.

Verification on Windows with Godot 4.6: `syntaxtiles/scripts/run-tests.ps1` passed the boot smoke test, Phase 01 (38), Phase 02 (44), Phase 03 (20), Phase 04 (54), Phase 05 (46), Phase 06 (46), and visual layout (240) checks. `python -m unittest discover -s syntaxtiles/tests -p 'test_*.py' -v` passed four tests. The timer checks use automated events; hands-on desktop and physical Android verification remain outstanding.

## UI Overlap Fixes, Strict Mobile Desktop Window & Multi-Platform Exports (Android APK, Windows EXE, Linux)

Audited every screen, modal, and gameplay stage across `320×568`, `360×640`, `360×720`, `360×740`, `360×800`, `390×760`, `390×844`, `390×884`, and `412×915` (including normal and large sentence text modes):
- Fixed `AdventureMap.gd` level badge/star overlaps (`CLEAR`, `MASTERED`, `CURRENT`, `START` labels moved beside medallions with automatic left/right clearance; `btn.custom_minimum_size` updated in `_relayout()` for narrow screens; tightened star sizing and Level 3 anchor spacing so zero badges, stars, or medallions overlap).
- Fixed `ComponentStage.gd` Stage 2 vertical overflow on `360×720`, `360×740`, and `390×760` viewports where Undo/Reset/Remove/Submit controls were pushed off-screen (`board` now expands vertically and switches to compact single-row tile bank below `780px` height).
- Enforced strict mobile portrait dimensions (`390×844`, non-resizable, centered, and aspect-locked on shorter desktop screens) in `project.godot` (`window/size/resizable=false`) and `Boot.gd` (`_enforce_mobile_desktop_window()`).
- Enabled `textures/vram_compression/import_etc2_astc=true` in `project.godot`, configured `syntaxtiles/export_presets.cfg` (Android, Windows Desktop, Linux with embedded `.pck` and `*.json` data filter; local debug keystore kept outside the repo in `~/.local/share/godot/debug.keystore`), and compiled all three debug exports under `syntaxtiles/build/` (gitignored).

Verification (Godot 4.6.stable Linux): `HeadlessSmokeTest.gd` (PASS), `Phase01Test.gd` (38/38), `Phase02Test.gd` (44/44), `Phase03Test.gd` (20/20), `Phase04Test.gd` (54/54), `Phase05Test.gd` (40/40), `Phase06Test.gd` (46/46), `VisualLayoutTest.gd` (240/240 including `360×720`), `apksigner verify` on `syntaxtiles/build/android/SYNTAXTILES.apk` (OK), and headless boot smoke test of `syntaxtiles/build/linux/SYNTAXTILES.x86_64` (OK). Manual visual/touch/audio verification on physical Android and Windows hardware remains pending.

## Articulated Character Avatars, Audio/Music System & Unified Gameplay UX

Added articulated 2D joint-rigged Knight (Boy) and Star-Mage (Girl) avatars (`MapAvatar.gd`, sliced from `Assets/characters/male.png` & `female.png` with mipmaps and 2-layer helmet/hat/bangs), player Name & Gender profile selection with framed portrait icons (`ScreenRouter.gd`, `StudentService.gd`), road-walking animations + long-distance Bird Shadow Pickup (Boy) and Starlight Teleport (Girl) animations on the Adventure Map, Gold/Silver/Bronze star podiums, and a billowing `CloudTransition` into gameplay (`Boot.gd`). Added 7 CC0 procedural SFX (`SfxPlayer.gd`), 5 looping music tracks (`MusicPlayer.gd`: Menu, progressing Village/Forest/Cavern map zones, and Mountain Retro gameplay) with answer volume ducking and Settings Music/SFX volume sliders. Unified Stages 1–3 gameplay UI (`GameplayBoard.gd`, `ComponentStage.gd`, `TileSocket.gd`, `TokenTarget.gd`, `JustificationDialog.gd`, `RoundSummary.gd`) with dashed drop-guide boxes, color-coded Stage 2 word chips, tap-anywhere-to-continue answer review, haptic vibration/shake, green/red screen-edge feedback glows, and figure-first Final Review & Results cards with medal/star figures.

Verification (Godot 4.6.stable Linux): `HeadlessSmokeTest.gd` (PASS), `Phase01Test.gd` (38/38), `Phase03Test.gd` (20/20), `Phase04Test.gd` (54/54), `Phase05Test.gd` (40/40), `Phase06Test.gd` (46/46), and `VisualLayoutTest.gd` (195/195 across `320×568`, `360×800`, `390×844`, `390×884`, `412×915`) passed with 0 failures. Also transcribed all 20 business-letter sentences from `sentences.docx` into `syntaxtiles/data/lessons/sentences_draft.json` (`status: "draft"`, validated with 0 diagnostics), restored Stage 2 role tile icons above color-coded words with auto-scope support (Scope dropdown hidden in interactive play), matched drop-box sizes to tile dimensions, moved tap-to-continue inline, and rebuilt `JustificationDialog` to match the Stitch HD vector design with A/B/C multiple-choice tiles. Physical Android haptic/audio/touch acceptance remains pending.

## Adventure Map (30 Levels) & Cross-Screen Typography Consistency

Built the full-screen 30-level Adventure Map backed by `Assets/backgrounds/background_levels.jpeg` (copied non-destructively to `syntaxtiles/assets/level_map/background_levels.jpeg` with mipmaps enabled), `map_idle.gdshader` (color-masked sparkling rivers/waterfalls, subtle canopy breeze, summit castle glow), and `AdventureMap.gd` (30 road-centered `PATH_ANCHORS`, exact `SEGMENT_WAYPOINTS` hugging every cobblestone curve, bridge, and cliff switchback, arc-length dotted trail with animated marching directional chevrons, compact `44×40` level medallions, chimney smoke, waterfall mist, glowing bridge lantern, summit clouds, butterflies, and drag/wheel/touch scrolling). Updated `ScreenRouter.gd` so the Adventure Map fills 100% of the viewport edge-to-edge under floating top/bottom HUD controls, opens immediately from the Welcome screen even when no approved lesson is active, and uses consistent typography sizes across Welcome, Settings, Map, Lessons, and Progress screens.

Verification (Godot 4.6.stable Linux): `HeadlessSmokeTest.gd` (PASS), `Phase04Test.gd` (54/54), `Phase06Test.gd` (46/46), and `VisualLayoutTest.gd` (190/190 across `320×568`, `360×800`, `390×844`, `390×884`, `412×915`) passed with 0 failures, plus visual verification of all 4 vertical map quarters and interactive desktop review. Manual visual and touch-scroll acceptance on physical Android hardware remains pending.

## UI Motion & Illustrated Wood Polish - Animated Meadow, Loading Screen & Typography

Added a reusable `AnimatedMeadowBackground` (`meadow_loop.gdshader` + `AnimatedMeadowBackground.gd/.tscn`) backed by the full-resolution `941×1672` mipmapped Emerald Meadows artwork (`emerald_meadows_hd.png`) with top-biased wide-window framing, subtle magnification sharpening, color-masked foliage sway, gentle grass breeze, softened morning sun glare/sunbeams, and realistic drifting veined leaves, 4-wing butterflies, sunlit cumulus clouds, and pollen motes (all pausing cleanly under Reduced Motion). Added a Stitch-aligned `LoadingScreen`, stationary SYNTAXTILES logo with leaf/block `logo_idle.gdshader`, hovering `S`/`V`/`O` ceramic tiles (`IdleMotion.gd`), illustrated cartoon wood-plank 9-slice SVGs (`syntaxtiles/assets/ui_svg/`), **Matcha Block** display titles/buttons paired with **Mochibop** body/sentence text (`GameStyle.gd`, `DevFontCatalog.gd`), and a debug-only `Dev Tools` section in Settings.

Verification (Godot 4.6.stable Linux): `HeadlessSmokeTest.gd` (PASS, including splash z-order, animated background loop/reduced-motion, and loading screen checks), `Phase03Test.gd` (20/20), `Phase04Test.gd` (54/54), `Phase05Test.gd` (40/40), `Phase06Test.gd` (46/46), `VisualLayoutTest.gd` (190/190 across `320×568`, `360×800`, `390×844`, `390×884`, `412×915`), and Python tests (`4/4 OK`) all passed with 0 failures, plus interactive OpenGL desktop verification with 0 shader or script errors. Manual visual acceptance on physical Android hardware remains pending.

## Phase 06.5 - Stitch fidelity correction, in progress

On `feat/phase-06-5-design-fidelity`, based on Phase 06 commit `d2ffafa`. Chrome rendered all 18 supplied HTML exports at a verified 390×884 CSS viewport and seven overlay states. All 18 pages have missing hosted images; the twelve additional user-supplied screenshots were copied for local reference and the original uncommitted files were left unchanged. The screen-by-screen mapping, browser dependency failures, screenshot filename mismatch, remaining major discrepancies and approval limits are in `VISUAL_FIDELITY_AUDIT.md`.

Implemented a reusable Godot wood/parchment/bevel style, welcome composition with exact embedded decorative blank tiles, framed gameplay HUD and progress tray, responsive Stage 1/2/3 placement, larger Stage 2 tile bank, scrollable token board, true-size Compound tile derivative, dynamic justification context and choices, reusable framed settings/progress/review/dialog panels, and a drag-preview shadow. Long choice controls now grow using measured label layout and remain inside a scrollable dialog. Original sentence and answer validation, state flow, scoring, persistence and publication gate remain in place. No Teacher Mode work was started.

Verification: `scripts/run-tests.ps1` passed smoke and Phase 01 (38), Phase 02 (44), Phase 03 (20), Phase 04 (54), Phase 05 (40), Phase 06 (46), and visual-layout (180) checks. Four Python tests passed with `python -m unittest discover -s syntaxtiles/tests -p 'test_*.py' -v`. Desktop OpenGL captures cover 390×884, 320×568, 360×800, 390×844 and 412×915; `docs/visual_evidence/` contains reference, before/after and comparison evidence. The tests check key bounds, label containment and scroll behavior, not complete visual fidelity.

**Not ready for visual acceptance:** remaining major differences include the Stage 1 and Stage 3 check docks, full tutorial, progress badge presentation, review/results styling, modal variants and map section seams. Boogaloo, Capriola and Sometype Mono files/licenses, approved audio, asset rights, approved corpus/justifications and client review are unresolved. No physical Android or hands-on desktop interaction testing was performed. See the audit for specific screen status; do not infer that the supplied academic content has been approved.

## Phase 06 - Student Mode development implementation

Implemented on `feat/phase-06-student-mode` in a separate worktree. The supplied landscape, logo, boards, tile artwork, winding-path map and dimensional level buttons are used for the splash/welcome, physical-interaction tutorial, lesson selection, adventure map, level preview, progress, settings, and pause/exit/timeout overlays. Start Game opens the current playable exercise from a publication-validated active lesson. Progress is derived independently of the map from stable lesson, level and exercise IDs; replays retain best results and unlocks. Five-level map sections repeat for larger lessons and optional authored anchors are validated. Results include star animation, particles and an unlock message, respecting reduced motion.

The normal student catalog currently contains **zero approved lessons**. The debug-only Explore Student Mode route uses a clearly labeled synthetic fixture and isolated `user://student_demo` data; it is not approved educational content. The existing direct gameplay preview remains available. Music/sound preferences are saved and applied to matching audio buses if present, but no licensed or approved audio files have been supplied. Large sentence text and reduced-motion options are saved. Teacher Mode remains outside this milestone.

Verification: `scripts/run-tests.ps1` passed the smoke test and Phase 01 (38), Phase 02 (44), Phase 03 (20), Phase 04 (54), Phase 05 (40), and Phase 06 (46) checks. Four Python tests passed with `python -m unittest discover -s syntaxtiles/tests -p 'test_*.py' -v`. Windows OpenGL renders of the student screens and pause, level preview, exit and timeout dialogs at 320×568 and 390×844 were inspected; interaction and Android-back tests use synthetic events. Hands-on mouse use, physical Android gestures/background behavior, screen-reader accessibility, full Stitch visual acceptance, approved fonts, audio and asset rights are still outstanding. A complete release cannot be claimed until those checks and client/adviser content and policy approvals are complete. The two-slot storage remains single-process and is not a power-loss durability guarantee.

## Phase 05 - Complete development round

Implemented on `feat/phase-05-complete-round` in a separate worktree. The debug preview now goes through Stage 3 physical structure tiles and mandatory justification, timed Final Review, one-time Check Answers, results, Retry and eligible Next Level. Original answers, corrections, per-component results and justification retries are retained. A monotonic deadline continues between stages and review; configurable manual/background pause defaults remain provisional. Timeout saves an incomplete attempt and opens learning review with retry. Results and best scores use checksummed two-generation local storage; preview data is isolated under `user://development_rounds`. Rewards and persistent level unlocks are idempotent per attempt. Retry uses a fresh random attempt ID.

Verification: `scripts/run-tests.ps1` passed the smoke test and Phase 01 (38), Phase 02 (44), Phase 03 (20), Phase 04 (54), and Phase 05 (40) checks. `python -m unittest discover -s syntaxtiles/tests -p 'test_*.py' -v` passed four tests. Windows OpenGL captures of Stage 3, review and results at 320×568 and 390×844 were inspected; review is scrollable. Automated mouse events and background notifications are synthetic. Real desktop-mouse testing, Android touch/background behavior, accessibility, and visual acceptance against Stitch remain outstanding.

Limitations: the student route remains blocked without approved lesson content. The fixture and questions are unapproved. Scoring, stars, unlock thresholds and pause/background defaults require client approval. The results panel uses supplied art but is not yet visually approved. Completed Phase 05 attempts are reconciled at round start if progress was not written; older attempt formats are not automatically migrated, and the two-slot store is not a power-loss durability guarantee. The existing same-scope identical-span multiple-role limitation remains. Original `main` worktree changes to `project.godot` and generated UID files were preserved.

## Phase 04 - Stage 2 development vertical slice

Implemented on `feat/phase-04-components` in a separate worktree. The existing GameplayBoard now transitions from Stage 1 into a scope-aware Stage 2 using the same round snapshot, HUD, background, timer, drag controller and justification dialog. Students can select stable token IDs and contiguous spans, link discontinuous segments with Add part, place repeated role tiles above words, change scopes, reposition or replace labels, remove, undo and reset. Same-scope partial overlaps are rejected; cross-scope overlaps are retained. The full submission is validated only on Submit; original assignments and per-item results are recorded before feedback and corrections. Successful mandatory justification locks Stage 2 and enters a Stage 3 placeholder.

Fixed an existing validator mismatch between JSON numeric token offsets and integer UI offsets. Approved alternatives are accepted; partial feedback uses the best matching approved answer set. An explicitly labeled debug-only menu entry now opens the Stage 1–2 development preview when running the project; normal Start Game remains guarded by the absence of approved content. The synthetic fixture and sample justifications remain unapproved, and preview attempts are not saved.

Verification: `scripts/run-tests.ps1` passed smoke and Phase 01 (38), Phase 02 (44), Phase 03 (20), and Phase 04 (54) checks. Four Python tests passed with `python -m unittest discover -s syntaxtiles/tests -p 'test_*.py' -v`. Windows renderer captures at 320×568 and 390×844 were inspected for the Stage 2 board and reasoning dialog; long sentences use an internal scroll region. Automated long-content tests cover scroll and token selection. Mouse/touch events in tests are synthetic; real desktop interaction and Android device testing remain outstanding. The original and Phase 03 worktree changes to `project.godot` were preserved untouched.

Known limitations: normal student launch still needs approved lesson selection; Stage 3 is a placeholder; preview scores and timeout policy remain provisional; tiny-screen usability and wrapped multi-segment label readability need physical-device review; simultaneous distinct role labels on exactly the same span within one scope are not supported. Fixture reasoning and client corpus require adviser review before publication.

## Phase 03 - Stage 1 development vertical slice

Implemented in the separate `feat/phase-03-stage-one` worktree: an illustrated gameplay board, HUD/countdown/score, stage tray, sentence board, clause slot, physical three-tile bank, and a mandatory textured reasoning dialog. A valid drop submits once to the existing `RoundSession`; original answer and retries remain in its attempt snapshot. Correct/incorrect feedback precedes correction and mandatory justification. Correct justification locks Stage 1 and shows a Stage 2 placeholder. Drag is disabled during modal feedback; duplicate/stale events and timeout are guarded.

The standalone preview uses a labeled synthetic development fixture and never publishes it. The fixture's new sample reasoning is unapproved. Normal student Start Game stays blocked until an approved lesson and active-lesson selection exist. No student attempt is persisted by the preview. Score values are provisional defaults with lesson overrides; no final score/reward implementation is claimed. The timer currently stops at the Stage 2 placeholder, and background/pause policy requires approval.

Verification: `scripts/run-tests.ps1` passed smoke, Phase 01 (38), Phase 02 (44), and Phase 03 (20) headless checks; the Phase 03 test simulates desktop mouse events including invalid and correct/incorrect drops, retries, locks, duplication and timeout. Four Python tests passed via `python -m unittest discover -s syntaxtiles/tests -p 'test_*.py' -v`. Windows renderer captures at 320×568 and 390×844 were visually inspected; the short-screen reasoning list scrolls. A real desktop-mouse interaction test and Android test remain unperformed. No adb/Android SDK was found. Development approval, visual polish against Stitch, Android touch/gesture performance, and small-screen accessibility still require human review.

## Phase 02 - Asset processing and UI components

Status: in progress; component foundations and asset processing are implemented, but production polish and physical-device acceptance remain open.

- `python syntaxtiles/tools/process_assets.py` preserved 34 originals under `assets_raw/` and generated 41 PNG derivatives (34 whole-image derivatives plus seven source-sheet regions), a source contact sheet and `docs/asset_audit/processed_manifest.json`. Source originals under `Assets/` were not changed. The pipeline supports optional `--grid-sheet` and `--grid CxR` slicing. It reports a painted background on the polished wooden sheet and missing fonts/audio.
- Seventeen requested component scenes and a standalone gallery exist. The twelve gameplay tile artworks are represented. Sentence text and reasoning labels remain editable Godot text. The visual layer emits placement intentions and does not grade answers. See `ARCHITECTURE.md` for component APIs and incompleteness.
- `scripts/run-tests.ps1`: smoke passed, Phase 01 38 checks passed, Phase 02 44 checks passed. `python -m unittest discover -s syntaxtiles/tests -p 'test_*.py' -v`: four tests passed. Godot gallery rendered at 320×568, 360×800 and 390×844 on Windows; images were inspected and the sentence board was adjusted to allow scrolling. These are desktop captures and synthetic events, not Android device results.
- Still required: refine the structural component scenes to match Stitch (especially HUD, tray, modal, selectable spans, and map states), validate nine-slice assets and long content visually, test real multi-touch and mouse emulation on Android, profile texture memory/frame rate, and confirm approved fonts/audio and asset rights. Android build toolchain and export templates remain unavailable. Gallery controls are not connected to the student shell.

## Phase 01 - Content and game-system foundations

Implemented: four versioned source-draft JSON files containing all 20 original sentences, source analysis paragraphs, structural classifications, provenance and stable token IDs; four synthetic development exercises covering all sentence structures and S/V/O/C/A; content and answer validators; scene-independent round state; bundled/custom lesson repository and versioned two-slot local storage for lessons, progress, attempts and settings. None of the client content or synthetic questions is adviser-approved. The source drafts are not playable lesson packages.

Validation evidence: `scripts/run-tests.ps1` passed the smoke test and 38 Phase 01 checks; `python -m unittest discover -s syntaxtiles/tests -p test_source_drafts.py -v` passed one corpus parity test. Tests use synthetic review records only; those records are not real approval. Source corpus: 20 imported, 60 missing justifications, two explicitly ambiguous O/Complement labels, total unresolved annotation count unknown. No Android or visual/device testing was performed.

Remaining Phase 01 work: transcribe source analyses into structured scopes and component keys without reinterpretation, build individual annotation review records, fully validate the mapped data and complete editor-facing publication/review workflows. The repository archives approved versions and accepts later drafts while protecting the archive. Review-field presence does not authenticate approval. Round timing, pause, scoring, rewards and student/teacher UI are later work. See `ARCHITECTURE.md` for the usable interfaces and `CONTENT_SCHEMA.md` for storage limitations.

## Phase 00 - Foundation

Status: complete on 2026-12-11 (Asia/Manila).

### Client corpus update

Registered 20 source exercises across four topics, with structural distribution 5 simple / 4 compound / 4 complex / 7 compound-complex. Reserved stable IDs and documented a review queue in `docs/content/SOURCE_REGISTER.md`. JSON imports: 0; complete stage justifications: 0 of at least 60; explicit `O/Complement` ambiguities identified: 2; total unresolved annotation issues: not yet counted. No content has been academically approved. Phase 01 will transcribe and validate drafts, not publish them.

The requested engineering document path is absent; the available source is `docs/Soft Eng/SYNTAXTILES_Software_Engineering_Documentation_v0.2.docx`. Its Git policy calls for reviewed stable `main`, integration `develop`, focused feature branches and reviewed pull requests, with no cache, exports, local saves or secrets committed. The source corpus copy in `docs/content/source/` has the same SHA-256 as the original in `docs/sentences/`.

### Findings

- The Git repository had no commits and all supplied files were untracked. Original content was retained.
- `Assets/` has 34 PNGs: consistent Emerald Meadows background art, logo, physical tiles, UI sheets, level-map backgrounds, and rewards/icons. `Assets/audio/` is empty.
- `Design/stitch/html/` has 18 reference screens spanning splash, welcome, stages, justification states, map, review, rewards, progress, settings, and overlays.
- The client sentence document contains 20 candidate exercises. It is not a published package and lacks authored justification questions. Adviser review remains required.
- The installed Godot is 4.6 stable, while the prior documentation names 4.7.2. Java, Android SDK, adb, and Godot Android export templates were not found.

### Delivered

- Root documentation, source-of-truth design guidance, requirements, architecture, schema plan, art inventory, licenses status, roadmap, and tests plan.
- Godot 4.6 Compatibility-renderer configuration targeting 390 x 844 portrait logical space.
- `Main.tscn`, `Boot.gd`, pure `NavigationState`, and `ScreenRouter` foundation.
- Repeatable PowerShell headless smoke command.
- Git ignores for Godot caches, Android build artifacts, and signing secrets.

### Actual verification

| Command | Result |
| --- | --- |
| `Godot_v4.6-stable_win64_console.exe --headless --path syntaxtiles --editor --quit` | Passed, exit 0; project imported and global classes scanned. |
| `./syntaxtiles/scripts/run-smoke.ps1` | Passed, exit 0; `SMOKE PASS: navigation and boot scene verified.` |
| `Godot_v4.6-stable_win64_console.exe --headless --path syntaxtiles --quit-after 2` | Passed, exit 0; app startup did not report script errors. |

### Known issues and manual checks

- The Phase 00 shell is a layout scaffold, not approved final visual UI. Its Start Game route cannot begin a round until a published lesson repository exists.
- Original art is outside `res://` and cannot ship to Android from its current location. Choose and review an ingestion strategy before building visual gameplay scenes.
- Font files, audio, license/provenance evidence, map overlay assets, individual UI sprite slices, Android toolchain, and export templates are missing.
- Test the welcome shell in the Godot editor and on a physical Android device only after the Android toolchain is installed; neither was manually run in Phase 00.

### Decisions awaiting approval

1. Install/pin the shared Godot engine version: remain on 4.6, or provision the previously specified 4.7.2 with matching export templates.
2. Approve scoring thresholds, timer duration, timeout/pause/background policy, level-unlock threshold, and reward definitions.
3. Confirm asset rights/provenance and choose the non-destructive Godot asset-ingestion approach.
4. Supply or approve local font and audio assets; confirm Android minimum/target SDK, supported devices, and signing ownership.
5. Approve grammar keys and author the justification questions/explanations before any lesson publication.

### Next task

Phase 01: implement source ingestion into 20 versioned, unapproved draft exercises, scoped/discontinuous data, schema validation, review diagnostics, and safe local lesson repository with headless tests. Do not implement gameplay or Teacher Mode in that milestone.
