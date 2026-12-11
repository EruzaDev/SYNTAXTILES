# SYNTAXTILES

Offline Android portrait educational tile-puzzle adventure for Grade 7 sentence construction practice. The app is built in Godot with GDScript; it will use locally authored lessons and deterministic validation.

## Current status

The student shell includes a welcome screen, tutorial, lesson selection, adventure map, progress and settings. Its normal gameplay route accepts approved lessons only; none are supplied yet. A debug-only synthetic lesson can exercise the student flow through all three stages, review and results. Teacher Mode and an Android build remain incomplete.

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

In a debug build, run the project and choose **Development Preview (Stages 1–3)** from the menu, or launch `Godot --path syntaxtiles res://tools/preview/Stage1Preview.tscn`. The preview uses a clearly labeled, unapproved synthetic fixture, stores its attempts separately in `user://development_rounds`, and is disabled in release builds. The normal Start Game route remains blocked until an approved lesson and active-lesson selection exist. In Stage 2, select a word, or tap the first and last words of a phrase, and drag a role tile above a selected word. For discontinuous groups, select one segment, choose **Add part**, then select another segment before dropping the tile. Tap a placed label before choosing Remove; drag it onto a new selection to reposition it. Stage 3 uses a wider structure tile. After all three reasons, review your work and choose Check Answers to save results.

To inspect the student screens with unapproved test data, dismiss the splash, scroll down the welcome screen, and choose **Explore Student Mode (draft)**. This debug-only mode stores its data under `user://student_demo`; it is not published content. Approved bundled lessons and approved local custom lessons are discovered separately in normal Student Mode.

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
- `docs/content/source/sentences.docx` is a byte-identical registered copy of the supplied master in `docs/sentences/`. All 20 exercises are transcribed into non-playable JSON drafts; structured academic annotations, justifications and adviser approval remain outstanding.
- No Android export is configured because its JDK, SDK, platform tools, and matching Godot export templates are absent.
