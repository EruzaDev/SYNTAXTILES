# SYNTAXTILES

Offline Android portrait educational tile-puzzle adventure for Grade 7 sentence construction practice. The app is built in Godot with GDScript; it will use locally authored lessons and deterministic validation.

## Current status

The student shell includes a welcome screen, tutorial, lesson selection, adventure map, progress and settings. No business-letter lesson has been approved for publication. In a debug build with no approved lesson, Start Game opens a visibly unapproved draft of the client's sentences. Release gameplay accepts approved lessons only. Teacher Mode remains incomplete.

Read [DESIGN.md](DESIGN.md), then the documents in [`docs/`](docs/), before changing the project. Persistent contributor instructions are in [AGENTS.md](AGENTS.md).

## Run locally

From the repository root on this development machine:

```powershell
& '.\syntaxtiles\scripts\run-smoke.ps1'
& '.\syntaxtiles\scripts\run-tests.ps1'
python -m unittest discover -s syntaxtiles/tests -p test_source_drafts.py -v
& 'C:\Users\Jian\AppData\Local\Godot\Godot_v4.6-stable_win64_console.exe' --path '.\syntaxtiles'
```

Set `GODOT_BIN` or pass `-GodotPath` to the smoke script on another machine.

To regenerate the Phase 02 derivatives (requires Pillow): `python syntaxtiles/tools/process_assets.py`. Source art is retained in `Assets/` and mirrored to `assets_raw/`. Inspect `docs/asset_audit/processed_manifest.json` and its warnings. For a development-only gallery, run Godot with `--path syntaxtiles res://tools/gallery/ComponentGallery.tscn`; it is not linked from the student shell.

In a debug build with no approved lesson, dismiss the splash and choose **Start Game**. One draft Business Letters lesson combines the client's 20 sentences in order: Request (1–5), Inquiry (6–10), Complaint (11–15), and Application (16–20). Map positions 21–30 are future levels without sentences. Draft saves use isolated `user://business_letter_draft` storage and display an unapproved-development label. Existing separate-topic draft progress is copied once to the combined lesson without deleting its original records; earlier `user://student_demo` progress is not migrated. The proposed answers and questions still need adviser review; release builds do not load them. A synthetic development fixture remains available to developers at `Godot --path syntaxtiles res://tools/preview/Stage1Preview.tscn`, not as a Settings button. In Stage 2, select a word, or tap the first and last words of a phrase, and drag a role tile above it. For discontinuous groups, select one segment, choose **Add part**, then select another segment before dropping the tile. Tap a placed label before choosing Remove; drag it onto a new selection to reposition it. After all three reasons, review your work and choose Check Answers to save results.

## Verified environment - 2026-12-11

| Tool | Result |
| --- | --- |
| OS | Windows 11 Home Single Language, 10.0.26300 (build 26300) |
| Godot | 4.6.stable.official.89cea1439 Standard, console executable at `%LOCALAPPDATA%\Godot` |
| Python | 3.11.9 |
| Pillow | 13.0.0 |
| Git | 2.55.0.windows.5 |
| Java/JDK | Not installed or not on `PATH`; `JAVA_HOME` unset |
| Android SDK / adb | Not installed or not on `PATH`; `ANDROID_HOME` and `ANDROID_SDK_ROOT` unset |
| Godot Android export templates | Not found |

The existing thesis baseline names Godot 4.7.2, while this machine supplies Godot 4.6. The project is deliberately configured and verified against 4.6 until the team approves and installs a single shared engine version.

## Repository layout

```text
Assets/                 Original client art; source archive, not yet copied into res://
Design/stitch/          Approved Stitch HTML/CSS visual references
docs/                   Requirements, architecture, content, art, test, and status records
syntaxtiles/            Godot project root
  src/                  Runtime source by layer
  data/                 Future bundled lesson packages
  tests/                Headless checks
  scripts/              Developer commands
```

## Important limitations

- The original art is outside the Godot resource root. Phase 00 keeps it untouched; the next art-integration milestone must use a reviewed, non-destructive ingestion plan.
- `docs/content/source/sentences.docx` is a byte-identical registered copy of the supplied master in `docs/sentences/`. All 20 exercises and 60 draft justifications are available in debug-only lesson packages; missing/ambiguous annotations and all questions still require adviser review before publication.
- No Android export is configured because its JDK, SDK, platform tools, and matching Godot export templates are absent.
