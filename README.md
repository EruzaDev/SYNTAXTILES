# SYNTAXTILES

Offline Android portrait educational tile-puzzle adventure for Grade 7 sentence construction practice. The app is built in Godot with GDScript; it will use locally authored lessons and deterministic validation.

## Current status

Phase 00 foundation is complete. `syntaxtiles/` contains a valid Godot 4.6 Compatibility-renderer project with a responsive portrait application shell, a small testable navigation boundary, and a headless smoke test. It deliberately does **not** yet contain gameplay, persistence, a published lesson, Teacher Mode, or an Android build.

Read [DESIGN.md](DESIGN.md), then the documents in [`docs/`](docs/), before changing the project. Persistent contributor instructions are in [AGENTS.md](AGENTS.md).

## Run locally

From the repository root on this development machine:

```powershell
& '.\syntaxtiles\scripts\run-smoke.ps1'
& 'C:\Users\Jian\AppData\Local\Godot\Godot_v4.6-stable_win64_console.exe' --path '.\syntaxtiles'
```

Set `GODOT_BIN` or pass `-GodotPath` to the smoke script on another machine.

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
- `docs/content/source/sentences.docx` is a byte-identical registered copy of the supplied master in `docs/sentences/`. Its 20 source exercises need transcription and adviser review; no lesson JSON or complete justification sets have been published.
- No Android export is configured because its JDK, SDK, platform tools, and matching Godot export templates are absent.
