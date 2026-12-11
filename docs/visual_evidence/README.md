# Visual evidence

- `stitch_browser/`: Chrome DevTools captures of all 18 original HTML exports at exactly 390×884 CSS pixels, plus seven interaction-overlay prototype states. `capture_metrics.json` records viewport, selected element geometry, computed font properties and failed HTML image resources. **All 18 pages had unavailable hosted images**; these renders are incomplete. No third-party hosted art was packaged into the game.
- `supplied_reference/`: copies of the 12 screenshots that were uncommitted in the user's original `SYNTAXTILES/Design/stitch/Screenshots/` directory at the start of this work. Original files were not modified. Their exact approval history is not encoded in the repository. The file named `stage_1_identify_the_clauses.png` depicts results; `Screenshot 2026-12-11 050624.png` depicts Stage 1.
- `godot_before_webp/`: Phase 06 baseline captures at commit `d2ffafa`.
- `godot_after_webp/`: current Phase 06.5 captures, including long text, placed components, incorrect/correct justification states and map/reward states.
- `comparisons/`: reference, before and after at 390×884. Where no matching supplied screenshot exists, the panel is explicitly labeled as a browser render with broken hosted images. Level preview, separate lessons and some overlay states have no exact one-to-one reference; comparisons are approximate context only.
- `asset_inventory.json` and the contact sheets record the inspected raster assets and HTML-embedded resources. The inventory is a file inspection, not a rights or academic approval record.

The Godot screenshot PNGs were generated with a labeled synthetic fixture at 390×884, 320×568, 360×800, 390×844 and 412×915. To keep review files compact, the copied evidence is WebP quality 92; pixel-accurate local originals remain in `user://visual-audit-before` and `user://visual-audit-after`. Different text, content, fonts and dynamic states make percentage similarity inappropriate. No physical Android device was used.

Development commands, from the repository root:

```powershell
node syntaxtiles/tools/visual/render_stitch_cdp.cjs
$env:SYNTAXTILES_VISUAL_PASS = 'after'
& "$env:LOCALAPPDATA\Godot\Godot_v4.6-stable_win64_console.exe" --path '.\syntaxtiles' --script res://tools/visual/CaptureVisual.gd
python syntaxtiles/tools/visual/package_evidence.py
```

The baseline was captured before Phase 06.5 code changes. Reproduce it only in a separate checkout/worktree of `d2ffafa` containing the development capture script; never reset an existing developer's worktree. The HTML includes remote Tailwind, font and image links, so browser results can change if those services become available.
