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

The inventory contains coherent background, logo, tile, map, icon, and UI-sheet art. It does not contain installed font files, audio, individual pre-sliced UI sprites, a separate dynamic map path/node set, or provenance/license records. These are asset-integration blockers, not permission to replace the style with flat controls.
