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

Phase 01 will add a source-to-draft ingestion boundary and scoped domain models. Ingestion must preserve original text, annotations, provenance and unresolved issues, with deterministic IDs from `docs/content/SOURCE_REGISTER.md`; it must not infer grammar. Validators distinguish draft diagnostics from the stricter publication gate. Repositories store immutable published versions and recoverable local edits; teacher preview does not write student progress. Rendering must support scrolling, wrapping, and linked discontinuous spans, with a scope selection strategy reviewed against the supplied corpus. Developer 1 owns transformation/validation; Developer 2 owns readable interaction and layout, with joint review.

## Asset boundary

Original art remains at repository `Assets/`, outside `res://`. Phase 00 makes no copy, move, or destructive conversion. Before a visual scene consumes it on Android, agree whether to relocate the approved source assets under `syntaxtiles/assets/`, generate tracked derivatives from a documented source manifest, or make the repository root the Godot project root. The chosen method must retain provenance and avoid duplicate editable masters.
