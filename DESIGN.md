# Design Baseline

## Source of truth

The latest approved visual references are the 18 Stitch exports under `Design/stitch/html/`; their design-system record is `Design/stitch/syntaxtiles_design_system.md`. They are visual specifications only. Do not embed their HTML, CSS, Tailwind CDN, remote font links, or data URIs in the Godot application.

Original PNG artwork is preserved under `Assets/`. The Phase 00 inventory is [docs/ASSET_MANIFEST.json](docs/ASSET_MANIFEST.json).

## Approved visual language

SYNTAXTILES is a premium 2.5D casual puzzle adventure, not a flat quiz app:

- Sunlit Emerald Meadows scenes frame portrait screens.
- Warm ivory ceramic grammar tiles have a substantial lower bevel, glossy highlights, and detached shadows when lifted.
- Wooden/parchment boards and dark slate recesses create physical slots and panels.
- Motion is short and tactile: lift about 120 ms, snap about 180 ms, and a brief horizontal error shake.
- The map is a vertically scrolling adventure path with data-driven level nodes, locks, stars, and a current-level indicator.
- Existing references call for Boogaloo display text, Capriola reading text, and Sometype Mono timer/numeric text. No font files or licenses are currently supplied.

## Phase 06.5 implementation and evidence

The reference frame is **390×884 CSS pixels**. The supplied Stitch system specifies walnut `#6E4423`, parchment `#FAF3E0`, ivory `#FFFBF0`, slate `#1F2D3D`, gold `#F59E0B`, 16 px page margins, 12–24 px radii, 5 px tile bevels, 120 ms lifts and 180 ms snaps. `GameStyle.gd` reconstructs reusable wood, parchment, reasoning and toggle materials with Godot StyleBox resources. The welcome uses the supplied scenic artwork and logo, plus three blank ivory decorative tiles recovered byte-for-byte from embedded Stitch image data. Reasoning choices scroll when necessary. Clause, component and structure tiles remain independently draggable physical artwork.

The supplied Stitch HTML files were rendered in Chrome at an emulated 390×884 viewport, but hosted image URLs are broken in every reference page. The separately supplied screenshot set is used where available; one file named `stage_1_identify_the_clauses.png` actually shows results, and `Screenshot 2026-12-11 050624.png` shows Stage 1. See `docs/VISUAL_FIDELITY_AUDIT.md` and `docs/visual_evidence/` for mappings, measurements and before/after captures. **The implementation is not yet an exact visual match or visually accepted.** Fonts, art rights, several screen details, physical input and Android acceptance remain unresolved. No browser HTML, remotely hosted artwork or student sentence text is embedded in the gameplay UI.

Current Stage 1 and Stage 3 sentence boards fit all text without scrolling, adjusting font size to the available parchment. Extremely long content can become very small; review readability on actual devices. Stage 2's separate interactive word board continues to scroll when needed.
