---
name: "SYNTAXTILES — Emerald Meadows"
description: "Premium 2.5D casual mobile tile puzzle adventure design system with physical ceramic-and-wood grammar tiles, recessed trays, and scenic Emerald Meadows framing."
---

## Overview

SYNTAXTILES is a 2.5D casual mobile puzzle adventure designed for Grade 7 students on Android portrait screens. The visual language pairs sunlit, hand-painted Emerald Meadows scenery with tactile, physical game pieces: warm ivory ceramic-like tiles with substantial 3D lower side faces, beveled edges, upper specular highlights, and soft contact shadows resting on polished wooden boards and recessed slate trays.

The style is **Tactile / 2.5D Casual Game**: approachable and vibrant for young teenagers, never preschool-like, and completely free of flat SaaS cards, radio buttons, or corporate chrome.

## Colors

The palette anchors on Emerald Forest (`#006030`) for primary game actions and HUD framing, paired with warm ivory tile faces (`#FFFBF0`), polished walnut wood frames (`#6E4423`), recessed slate trays (`#1F2D3D`), and five high-contrast grammatical tile identities (Subject Blue, Verb Golden Amber, Object Purple, Complement Pink, Adverbial Turquoise).

```yaml
colors:
  tile-ivory: "#FFFBF0"
  tile-bevel: "#D6CCB4"
  tile-ink: "#1E293B"
  wood-frame: "#6E4423"
  wood-bevel: "#4A2B13"
  wood-highlight: "#9A663B"
  parchment: "#FAF3E0"
  parchment-ink: "#231910"
  tray-recess: "#1F2D3D"
  tray-slot: "#141F2B"
  tray-rim: "#7B8FA6"
  gold-accent: "#F59E0B"
  gold-bevel: "#B45309"
  success-tile: "#15803D"
  success-bevel: "#166534"
  error-tile: "#DC2626"
  error-bevel: "#B91C1C"
  tile-subject: "#2563EB"
  tile-subject-bevel: "#1E40AF"
  tile-verb: "#EAB308"
  tile-verb-bevel: "#A16207"
  tile-object: "#9333EA"
  tile-object-bevel: "#6B21A8"
  tile-complement: "#DB2777"
  tile-complement-bevel: "#9D174D"
  tile-adverbial: "#0F766E"
  tile-adverbial-bevel: "#115E59"
  light:
    primary: "#006030"
    on-primary: "#FFFFFF"
    primary-container: "#1B7A43"
    on-primary-container: "#ABFFBF"
    secondary: "#45664C"
    on-secondary: "#FFFFFF"
    secondary-container: "#C7ECCB"
    on-secondary-container: "#4B6C52"
    tertiary: "#8C3443"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#AB4C5A"
    on-tertiary-container: "#FFE7E8"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#93000A"
    background: "#F6FBF3"
    on-background: "#181D18"
    surface: "#F6FBF3"
    surface-dim: "#D7DBD4"
    surface-bright: "#F6FBF3"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F0F5ED"
    surface-container: "#EBEFE7"
    surface-container-high: "#E5EAE2"
    surface-container-highest: "#DFE4DC"
    on-surface: "#181D18"
    surface-variant: "#DAE6D9"
    on-surface-variant: "#3F4940"
    outline: "#6F7A6F"
    outline-variant: "#BECABD"
    inverse-surface: "#2D322D"
    inverse-on-surface: "#EEF2EA"
    inverse-primary: "#80D998"
    shadow: "#000000"
    scrim: "#000000"
  dark:
    primary: "#80D998"
    on-primary: "#00391A"
    primary-container: "#1B7A43"
    on-primary-container: "#ABFFBF"
    secondary: "#ABCFB0"
    on-secondary: "#173721"
    secondary-container: "#2E4E36"
    on-secondary-container: "#9ABE9F"
    tertiary: "#FFB2BA"
    on-tertiary: "#5F1223"
    tertiary-container: "#AB4C5A"
    on-tertiary-container: "#FFE7E8"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#101510"
    on-background: "#DFE4DC"
    surface: "#101510"
    surface-dim: "#101510"
    surface-bright: "#353A35"
    surface-container-lowest: "#0B0F0B"
    surface-container-low: "#181D18"
    surface-container: "#1C211C"
    surface-container-high: "#262B26"
    surface-container-highest: "#313631"
    on-surface: "#DFE4DC"
    surface-variant: "#3F4940"
    on-surface-variant: "#BECABD"
    outline: "#899488"
    outline-variant: "#3F4940"
    inverse-surface: "#DFE4DC"
    inverse-on-surface: "#2D322D"
    inverse-primary: "#016D38"
    shadow: "#000000"
    scrim: "#000000"
```

## Typography

Expressive game display typography uses **Boogaloo** for level titles, tile abbreviations, and primary game buttons, paired with **Capriola** for high-legibility sentences, grammatical labels, and justification questions, and **Sometype Mono** for timers and numeric scores.

```yaml
typography:
  display-lg:
    fontFamily: "Boogaloo"
    fontSize: 40px
    fontWeight: 400
    lineHeight: 44px
    letterSpacing: 0.5px
  display-lg-mobile:
    fontFamily: "Boogaloo"
    fontSize: 30px
    fontWeight: 400
    lineHeight: 34px
    letterSpacing: 0.4px
  headline-lg:
    fontFamily: "Boogaloo"
    fontSize: 28px
    fontWeight: 400
    lineHeight: 32px
    letterSpacing: 0.25px
  headline-lg-mobile:
    fontFamily: "Boogaloo"
    fontSize: 24px
    fontWeight: 400
    lineHeight: 28px
    letterSpacing: 0.2px
  headline-md:
    fontFamily: "Boogaloo"
    fontSize: 20px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0.15px
  title-md:
    fontFamily: "Capriola"
    fontSize: 18px
    fontWeight: 400
    lineHeight: 26px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Capriola"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Capriola"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Boogaloo"
    fontSize: 18px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0.25px
  label-sm:
    fontFamily: "Capriola"
    fontSize: 11px
    fontWeight: 400
    lineHeight: 14px
    letterSpacing: 0.2px
  mono-md:
    fontFamily: "Sometype Mono"
    fontSize: 14px
    fontWeight: 700
    lineHeight: 18px
    letterSpacing: 0px
```

## Layout & Spacing

Designed for Android portrait viewports (`390×884` mobile frame) with a consistent vertical game architecture:
- **Gameplay Screens (Stages 1–3)**: Compact top wooden HUD (square back button, stage progress bar, star/score pill), central wooden sentence board (`bg-wood-frame` + `bg-parchment`), lower interactive tile bank (`tray-recess`), and bottom circular 3D action dock (Reset, Hint, Check).
- **Modal & Summary Screens (Justification 1–6, Final Review, Results, Progress, Settings, How to Play, Overlays)**: Scenic Emerald Meadows backdrop (`uploads/emerald-meadows-at-morning-light-6015be.png`) with a soft slate scrim (`bg-tray-slot/25` to `/70`), top leafy wooden header (`ui_wood_leaf_banner.png`) + square wooden back button (`ui_wood_square_btn.png`), centered 2.5D wooden-and-parchment container box topped by an overlapping royal-blue & gold ribbon (`ui_blue_ribbon.png`), and an oval green wooden primary CTA (`ui_wood_oval_green_btn.png`).
- **Adventure Level Map (`LevelSelect.html`)**: Locked `390×884` mobile frame with an internal vertical scroll container (`#map-scroll`) winding through Emerald Meadows terrain and dimensional level nodes.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  page-margin: 16px
```

## Elevation & Depth

Every interactive game piece uses physical 2.5D depth rather than flat borders:
- **2.5D Container Box**: Outer walnut wood frame (`bg-wood-frame`, `border-t-2 border-wood-highlight`, `border-b-[6px] border-b-wood-bevel`, `shadow-2xl`) housing a warm parchment interior (`bg-parchment`, `border-2 border-tile-bevel`, `shadow-inner`), crowned by an overlapping `ui_blue_ribbon.png` title banner (`-mb-gutter-md`, `z-20`).
- **Resting Tile**: `5px` solid lower bevel face (`border-b-[5px]`), subtle `1px` inner upper-edge highlight, and soft contact shadow (`0 6px 10px -2px rgba(0,0,0,0.32)`), or pre-rendered glossy 3D ceramic tile PNGs.
- **Pressed Tile / Button**: Translates `2px–3px` downward (`active:translate-y-[2px]`) with bevel compressed.
- **Lifted / Dragging Tile**: Scaled to `1.08–1.10`, elevated upward with an amber outer glow and detached drop shadow.
- **Recessed Slot**: Inset dark slate (`bg-tray-recess` / `bg-tray-slot`) with subtle rim highlight when a lifted tile hovers above it.

## Shapes

Generous, tactile corners give tiles and wooden boards a polished ceramic and carved-wood feel.

```yaml
rounded:
  sm: 6px
  DEFAULT: 12px
  md: 14px
  lg: 18px
  xl: 24px
  full: 9999px
```

## Motion & Micro-interaction

Interactions feel snappy and spring-loaded: lifting a tile responds within `100ms`, snapping into a recessed slot lands with a crisp overshoot curve, and incorrect placements trigger a brief horizontal shake.

```yaml
motion:
  tile-lift:
    duration: 120ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0.9, 0.3, 1.15)
  tile-snap:
    duration: 180ms
    delay: 0ms
    timingFunction: cubic-bezier(0.34, 1.56, 0.64, 1)
  panel-enter:
    duration: 240ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
```

## Voice & Content Strategy

- **Tone**: Encouraging, crisp, and game-like—engaging for Grade 7 students without being childish.
- **Capitalisation**: Uppercase `Boogaloo` display for ribbon headers and primary oval CTAs; Title Case for secondary labels and tile names; Sentence case for grammatical sentences and justification prompts.
- **Terminology**: Always use "Clause", "Subject", "Verb", "Object", "Complement", "Adverbial", "Simple", "Compound", "Complex", "Compound-Complex", and "Justify".

## Glossy 3D Tiles & UI Sprites

- **Stage 1 Clause Tiles (`uploads/`)**: `glossy-independent-clause-tile-8ed9d3.png` (IC), `glossy-purple-dependent-clause-tile-6d8403.png` (DC), `ic-dc-both-tile-927201.png` (IC + DC Both).
- **Stage 2 Component Tiles (`uploads/`)**: `glossy-blue-subject-tile-5e3bff.png` (S), `glossy-golden-verb-tile-5df6c4.png` (V), `glossy-purple-object-tile-26bf29.png` (O), `glossy-pink-complement-tile-6601dd.png` (C), `glossy-teal-adverbial-grammar-tile-09225b.png` (A).
- **Stage 3 Structure Tiles (`uploads/`)**: `glossy-sapphire-simple-syntax-tile-c7a93d.png` (Simple), `glossy-compound-puzzle-tile-1276f3.png` (Compound), `complex-sentence-structure-badge-bcdcbc.png` (Complex), `glossy-compound-complex-puzzle-tile-ced364.png` (Compound-Complex).
- **2.5D UI Kit (`images/sprites/`)**: `ui_wood_leaf_banner.png`, `ui_blue_ribbon.png`, `ui_wood_square_btn.png`, `ui_wood_oval_green_btn.png`, `ui_pill_cream.png`, `ui_pill_gold.png`, `ui_pill_green.png`, `ui_pill_red.png`, `ui_parchment_scroll.png`, `ui_sparkle_gold.png`, `ui_burst_green.png`.

## Wireframe Architecture (18 Student Mode Screens)

1. **Onboarding & Navigation**: `Splash.html` → `Welcome.html` ↔ `HowToPlay.html` / `Settings.html` → `LevelSelect.html` ↔ `Progress.html`.
2. **Core 3-Stage Puzzle Loop**: `Stage1Clauses.html` (Clauses) → `Stage2Components.html` (S/V/O/C/A tagging) → `Stage3Structure.html` (Sentence Structure).
3. **Mandatory Justification Challenge (6 States)**:
   - `JustificationModal.html` (Frame 1 — After Correct Answer)
   - `JustificationIncorrectAnswer.html` (Frame 2 — After Incorrect Answer with original vs. corrected tile)
   - `JustificationDefault.html` (Frame 3 — Default Unselected)
   - `JustificationSelected.html` (Frame 4 — Selected Choice A with golden highlight)
   - `JustificationRetry.html` (Frame 5 — Incorrect Choice B + educational hint)
   - `JustificationSuccess.html` (Frame 6 — Emerald glow & transition)
4. **Review, Rewards & Overlays**: `FinalReview.html` → `Results.html`, plus `GameplayOverlays.html` (Pause, Resume, Exit, Time Up, Unlocked, Badge, Reset).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Modal** → `@components/modal.html` — `modal-standard`, `modal-alert`, `modal-drawer`
- **Tile** → `@components/tile.html` — `tile-default`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
