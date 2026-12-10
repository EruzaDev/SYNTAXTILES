# Development Status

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
