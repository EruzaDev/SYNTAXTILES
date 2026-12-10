# Art Direction

## Target

Premium 2.5D Casual Puzzle Adventure for Grade 7 learners. The experience should feel like a polished mobile tile game: physical ceramic grammar tiles, glossy depth, warm wooden boards, dark recessed slate targets, and sunlit Emerald Meadows scenes.

## Palette and materials

| Element | Baseline |
| --- | --- |
| Forest action / HUD | `#006030` |
| Ivory tile face | `#FFFBF0` |
| Walnut frame | `#6E4423` |
| Recessed slate | `#1F2D3D` |
| Selection gold | `#F59E0B` |
| Success / error | `#15803D` / `#DC2626` |

Use the supplied art and the full values in `Design/stitch/syntaxtiles_design_system.md` rather than approximating new generic UI styles.

## Motion

Lift: roughly 120 ms. Snap: roughly 180 ms with a small overshoot. Panels: roughly 240 ms. Pressed controls move down 2-3 px; lifted tiles scale about 1.08-1.10 and gain a warm glow/drop shadow. Honor future reduced-motion settings.

## Asset readiness

The source inventory contains background, logo, all twelve gameplay tile artworks, map art, reward icons and UI sheets. Phase 02 produces a separate manifest at `docs/asset_audit/processed_manifest.json` and an original-image contact sheet. All 34 originals remain under `Assets/` and are mirrored byte-for-byte under `assets_raw/`. Fonts, audio, provenance/license records and a standalone dynamic map path are missing. The polished wooden sprite sheet has a painted background and needs manual extraction or a clean source. Map backgrounds include painted paths; interactive nodes must remain separate.
