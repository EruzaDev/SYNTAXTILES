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

## Phase 00 visual boundary

The boot shell uses only temporary color-and-layout scaffolding. It is not visual approval evidence and must be replaced with reusable Godot components based on the approved art before student-facing gameplay review. This avoids copying, slicing, or silently substituting original artwork before the asset-ingestion decision is approved.
