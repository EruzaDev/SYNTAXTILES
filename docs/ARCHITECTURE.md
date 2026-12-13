# Architecture and Module Ownership

## Shape

```text
Godot Control scenes (views/components)
            | signals and view models
Application controllers (round, lesson, teacher workflows)
            | immutable snapshots / commands
Domain (validation, justification, scoring, progression)
            | repository interfaces
Infrastructure (JSON files, atomic saves, audio, settings)
```

Visual scenes do not calculate grammar answers or write files. Domain code must load without Control scenes. Autoloads are reserved for truly app-wide composition such as settings/audio after those modules exist; there is no gameplay singleton in Phase 00.

## Established Phase 00 modules

| Path | Owner | Responsibility |
| --- | --- | --- |
| `src/bootstrap/Boot.gd` | App composition | Connects shell route requests to pure state. |
| `src/core/navigation/NavigationState.gd` | Core | Validates and holds the current shell route. |
| `src/ui/ScreenRouter.*` | UI | Presents shell copy and emits route requests; owns no business rules. |
| `tests/HeadlessSmokeTest.gd` | Quality | Loads the boot scene and tests navigation without visual interaction. |
| `scripts/run-smoke.ps1` | Quality | Repeatable local headless test entry point. |

## Proposed two-developer ownership

| Area | Primary owner | Review partner |
| --- | --- | --- |
| Domain, application controllers, persistence, schemas, test fixtures | Developer 1 | Developer 2 |
| Godot scenes, reusable UI components, art integration, interaction polish | Developer 2 | Developer 1 |
| Requirements, approved lesson content, release verification | Shared with research team | Both developers |

Ownership is a review/merge boundary, not permission to bypass interface review. Confirm it with the two-person team before Phase 01.

## Planned module boundaries

- `src/domain/`: typed exercise snapshots, answer validators, justification records, score policy, progression rules.
- `src/application/`: round lifecycle, lesson publishing, teacher workflows, application commands.
- `src/infrastructure/`: local JSON repositories, schema migration, recoverable file writes, settings, audio.
- `src/ui/components/`: physical tiles, boards, buttons, modal, HUD, and map node scenes.
- `src/gameplay/`: scene-specific adapters only; no authoritative scoring or validation.
- `data/lessons/`: versioned bundled lessons and development fixtures.

Phase 01 provides source-to-draft ingestion, explicitly validated dictionary models, independent answer validation, round state and two-generation local storage. Source annotation mapping and approval are still pending. Rendering must support scrolling, wrapping, and linked discontinuous spans, with a scope selection strategy reviewed against the supplied corpus. Developer 1 owns transformation/validation; Developer 2 owns readable interaction and layout, with joint review.

## UI developer interfaces

- `LessonRepository.new(base = "user://store")`: `load_bundled(path)`, `save_custom(lesson)`, `load_custom(id)`, `load_version(id, version)` return dictionaries with `ok`, `data` or `error`; current-lesson loads include `diagnostics`. Approved versions are archived immutably; a later draft uses a higher version. Bundled access is read-only. Source drafts are not playable.
- `ContentValidator.new().validate(lesson, publish = false)` returns an array of diagnostic strings; an empty array means the requested structural checks pass, not that an adviser has approved the content.
- `AnswerValidator` offers `check_clause(exercise, answer)`, `check_structure(exercise, answer)`, `check_components(exercise, assignments)`, and `check_justification(question, choice_id)`. Component assignments contain `scope_id`, `role`, `ranges`; results include correctness, canonical correction, per-item results and extra count.
- `RoundSession.new()` exposes `start(lesson, level_id, exercise_id, attempt_id, preview = false)`, `submit_answer(value)`, `submit_justification(choice_id)`, `interrupt("timed_out" | "abandoned")`, `finalize()` and `snapshot()`. Commands return `{ok, state, stage}` plus feedback or error. States are `uninitialized`, `answer`, `justification`, `review`, `completed`, `timed_out`, and `abandoned`. Passing `preview=true` permits structurally valid unapproved fixtures; real student rounds require publication validation. Snapshots and input are copied; snapshots contain answer keys and UI must not show them before submission.
- `VersionedStore.new(base).write(kind, id, data)` and `.read(kind, id)` support `lessons`, `progress`, `attempts` and `settings` namespaces, returning `ok`, `generation`, `data`, `recovered` or `error`. The round controller does not itself write player data; its host coordinates storage.

Phase 05 adds `RoundOutcome.calculate(attempt, policy)` for initial-answer/first-reason scoring and `RoundArchive.new(base).save(attempt, outcome, unlock_at)` for immutable attempt storage and idempotent best-score/reward indexing. Attempt and progress writes are separate: a failed progress write is retried with the same attempt, and `reconcile()` replays completed attempts at the start of a round after an interruption between writes. Errors are surfaced; two-slot storage is not a concurrent-writer or power-loss durability guarantee. `GameplayBoard.restart_requested(level_id)` lets a host construct a fresh round and attempt ID. Its monotonic deadline is shared by all three stages, checks expiry before accepting input, and freezes as soon as the last justification succeeds. `RoundSession.record_elapsed` stores the frozen elapsed and remaining seconds before finalization or interruption. The debug preview uses a separate `user://development_rounds` store; production hosts must supply approved content and handle restart signals.

Phase 06 adds `StudentService` for discovering publication-validated bundled and local lessons, persisted preferences and active selection. `StudentProgression.levels(lesson, progress)` derives unlock/current/completed/mastered state from stable IDs; the map is a view of that state, not its authority. `RoundArchive` retains best results per exercise and can record provisional earned badge IDs alongside progress. Its archived attempt includes the lesson's stable level/exercise IDs so recovery can rebuild badge awards without duplicating them. `BadgeProgression` combines stored award IDs with legacy progress, and `StudentService.badges()` exposes per-lesson earned/locked badge states. The shell hosts `AdventureMap` and `Tutorial` Godot scenes, then instantiates the existing GameplayBoard only after checking level access. Debug fixture exploration uses `user://student_demo`; the publication gate remains active for normal play. Map anchors repeat over five-level illustrated sections and can be overridden in lesson settings.

When no approved lesson exists, a non-headless debug build combines the four source topic packages into one explicitly labeled 20-level business-letter draft through the normal Start Game action. Level and exercise IDs remain unchanged. Progress from the former separate topic lessons is copied once into the new lesson ID, with the original saves and immutable attempts retained; a five-level topic-completion badge does not count as completion of the combined lesson. Draft progress uses `user://business_letter_draft`, separate from production and the older `user://student_demo` saves. Map positions after the actual levels are future placeholders. Release builds and `RoundSession.start(..., preview=false)` retain the approval gate. Justification presentation shuffles a copy of authored choices; grading and recorded attempts use stable choice IDs.

Source-draft-to-playable mapping, annotation edit invalidation, human review capture and teacher preview orchestration are still pending. Archiving a published version and updating the current version are two separate writes; a failure can leave a valid archived version without changing the current version, which callers must report.

## Asset boundary

Original art remains at repository `Assets/`, outside `res://`. Phase 00 makes no copy, move, or destructive conversion. Before a visual scene consumes it on Android, agree whether to relocate the approved source assets under `syntaxtiles/assets/`, generate tracked derivatives from a documented source manifest, or make the repository root the Godot project root. The chosen method must retain provenance and avoid duplicate editable masters.

Phase 02 uses generated derivatives in `syntaxtiles/assets/`, and a byte-identical source archive in `assets_raw/`; `Assets/` remains the original source. `syntaxtiles/tools/process_assets.py` regenerates derivatives and the separate audit manifest. Only source art, not user-authored sentence or reasoning text, is rasterized. Source and generated files remain independently inspectable.

`PhysicalTile` exposes `artwork`, `tile_id`, `interaction_enabled`, and `set_visual_state(state)`. `TileSocket` exposes `socket_id`, `accepts_tiles`, and `set_highlight(bool)`. `DragController` is a high-priority `CanvasLayer` with a preview outside clipped containers; it emits `drop_requested(tile, socket)` and `drag_cancelled(tile)` without grading. Add one controller per screen. It handles mouse, touch, touch emulation filtering, tap selection, touch offset and multi-touch interruption. The screen must decide whether to accept placement and update the gameplay model. `ReasoningChoiceTile` exposes dynamic `choice_text` and selected toggle state. `SentenceBoard` exposes its dynamic label at `Margin/Scroll/Sentence`; the parent is a clipped non-scrolling Control and GameplayBoard adjusts the font to fit the entire sentence.

The component gallery at `res://tools/gallery/ComponentGallery.tscn` is a developer scene and is not reachable from the student shell. Several components are foundation scenes, not yet complete production interfaces: `GameDialog` still needs a fully composed modal, `GameHUD` needs approved texture styling and semantic progress, `TileBank` needs its recessed tray art, `StageProgressTray` needs stage-state binding, `LevelNode` needs lock/star states, and word selection still needs span grouping and keyboard/screen-reader review. A student screen must own those integrations; no game logic belongs inside visual components.

`GameplayBoard.tscn` exposes `start_lesson(lesson, level_id, exercise_id, attempt_id, preview=false)` and signals `exit_requested`, `stage_two_entered`, and `stage_three_entered`. It snapshots a `RoundSession`, disables drag while feedback and mandatory justification are active, and passes authored choices to the domain. `JustificationDialog` emits `choice_submitted(id)` and receives `present(question, initially_correct)` / `show_feedback(correct, hint)`; it owns no grading. Original answers are recorded before corrections. The monotonic deadline continues through Stages 1–2 and stops at the Stage 3 placeholder; pause/background policy and a persistent round timer remain unresolved. The board's 20/10 first-attempt score is provisional and can be overridden through `lesson.settings.scoring.stage_points` / `justification_points`; score policy and persistence still belong in the domain layer before research use.

Phase 04 adds `ComponentWorkspace`, a scene-independent editor for token-ID selection, scope changes, linked segments, placement/replacement, move, remove, undo, and reset. `ComponentStage` renders its current scope, displays physical role tiles above segment starts, and emits the full assignment set on Submit. The validator compares integer token indices consistently across GDScript and JSON, tracks original per-submission and expected-item results, and chooses the best matching approved analysis for partial feedback (ties use the first authored analysis). Exact approved alternatives remain accepted. Same-scope overlapping ranges are rejected except exact-span replacement; cross-scope overlaps are preserved. Simultaneous distinct roles on an identical span in the same scope are not supported by this editing UI.
