# SYNTAXTILES: Digital Game Mechanics — To-Do List

Checklist mapped directly from the **SYNTAXTILES: Digital Game Mechanics** requirements, cross-referenced with the current codebase state and open GitHub issues (`#6`–`#10`).

> **Legend:** `[x]` Implemented in current dev build (see `docs/DEVELOPMENT_STATUS.md` for verification scope) · `[ ]` Pending implementation, polish, content approval, or device verification.

---

## 1. App Launch, Loading & Welcome Screen

- [x] Display a clean launch **Loading Screen** (`LoadingScreen.tscn`) and **Splash Screen** (`Splash.tscn`) with the animated Emerald Meadows background.
- [x] Display `"Welcome to SYNTAXTILES"` and the approved overview copy:
  > *"Master sentence construction by dissecting clauses, syntactic components, and sentence structures—and prove your grammar skills through interactive justifications."*
- [x] Provide **Start Game** and **How to Play** actions on the Welcome screen.
- [ ] **Main Menu / Welcome visual polish** (Issue `#6`): align layout, spacing, and typography (`Boogaloo` / `Capriola`) with the Stitch reference (`Design/stitch/html/syntaxtiles_welcome/`) so primary actions fit cleanly without awkward scrolling on portrait screens.
- [ ] **Enable published Start Game flow** (Issue `#7`): adviser-approved lessons are still required for release. Debug builds without approved content now enter clearly marked business-letter drafts directly through Start Game.
- [ ] Polish the **How to Play** interactive tutorial to full Stitch visual fidelity (Issue `#9`).

---

## 2. Tactile Physical Tiles Across All Stages

> *Client note: "Make sure na tiles talaga siya yung tinataas baga each stage" — every stage must use real, colorful, tactile ceramic/puzzle tiles that physically lift when picked up and snap into place.*

- [x] Reusable `PhysicalTile` (`PhysicalTile.tscn` / `PhysicalTile.gd`) and `DragController` (`DragController.tscn` / `DragController.gd`) with lift preview, detached drop shadow, and snap feedback.
- [x] Stage 1 uses physical clause tiles (`Independent Clause`, `Dependent Clause`, `Both`).
- [x] Stage 2 uses physical color-coded component tiles (`Subject`, `Verb`, `Object`, `Complement`, `Adverbial`).
- [x] Stage 3 uses physical sentence-structure tiles (`Simple`, `Compound`, `Complex`, `Compound-Complex`).
- [ ] Verify and refine physical **lift animation (~120 ms)**, **detached shadow**, **snap (~180 ms)**, and **touch offset** on real Android touchscreens across all three stages (Issue `#10`).
- [ ] Review tile contrast, sizing, and readability on small portrait screens (`320×568`–`412×915`) for Grade 7 students (Issue `#9`).

---

## 3. Stage 1: Identify the Clauses

- [x] Display the exercise sentence cleanly on the digital sentence board (with wrapping and scrolling for long sentences).
- [x] Allow the student to identify whether the sentence has an **Independent Clause**, **Dependent Clause**, or **Both**.
- [x] Drag and drop (or tap-select and place) the physical clause tile into the Stage 1 socket on the board.
- [x] **If correct:** tile glows green, opens the mandatory **Justification Pop-up** to select/confirm the grammatical reason, locks Stage 1 in green, and automatically advances to Stage 2.
- [x] **If incorrect:** tile triggers a red error shake, reveals the correct answer, and still requires completing the **Justification Pop-up** for the corrected answer before locking green and advancing to Stage 2.
- [x] Preserve the student's original first attempt separately from the corrected answer and justification retries.
- [ ] Complete Stitch visual fidelity polish for the Stage 1 check dock and tile tray (Issue `#9`).
- [ ] Author and get adviser approval for all real Stage 1 justification questions, choices, hints, and explanations (Issue `#7`).

---

## 4. Stage 2: Identify the Components

- [x] Display the sentence on the interactive token board so students can tap to highlight individual words, contiguous phrases, or discontinuous spans (**Add part**).
- [x] Support classifying words/phrases as **Subject**, **Verb**, **Object**, **Complement**, or **Adverbial** with repeated roles and clause scopes.
- [x] Drag physical labeled tiles and place them above their corresponding words or phrases in the Stage 2 area.
- [x] Allow moving, replacing, removing, undoing, and resetting placed tiles freely until the student taps **Submit**.
- [x] **If correct:** placed tiles glow green, trigger the **Justification Pop-up**, lock Stage 2 in green, and advance to Stage 3.
- [x] **If incorrect:** misplaced tiles shake red, reveal the correct component labels, require completing the **Justification Pop-up** for the corrected labels, then turn green and advance to Stage 3.
- [ ] Review wrapped multi-segment label readability and touch ergonomics on physical Android devices (Issue `#10`).
- [ ] Author and get adviser approval for all real Stage 2 component answer keys, accepted alternatives, and justification questions (Issue `#7`).

---

## 5. Stage 3: Identify the Sentence Structure

- [x] Display the sentence alongside the student's completed Stage 1 & Stage 2 progress context.
- [x] Allow determining whether the sentence is **Simple**, **Compound**, **Complex**, or **Compound-Complex**.
- [x] Drag and drop the physical structure tile into the Stage 3 section of the board.
- [x] **If correct:** tile glows green, opens the **Justification Pop-up** confirming the structural rule (e.g., independent vs. dependent clauses), locks green, and advances to the Final Step.
- [x] **If incorrect:** tile shakes red, reveals the correct sentence structure, requires completing the **Justification Pop-up**, then turns green and advances to the Final Step.
- [ ] Complete Stitch visual fidelity polish for the Stage 3 check dock and layout (Issue `#9`).
- [ ] Author and get adviser approval for all real Stage 3 justification questions and structural explanations (Issue `#7`).

---

## 6. Final Step: Auto-Check, Scoring, Timer & Progression

- [x] Countdown timer running across Stages 1–3 and Final Review (`CountdownDisplay`, monotonic deadline, timeout handling).
- [x] Automatic score tally tracking performance across stages and justifications (`RoundOutcome`).
- [x] **Check Answers** final review showing original attempts, corrections, and justification log before finalizing once.
- [x] Award **points + stars** upon round completion, with star celebration feedback (respecting Reduced Motion).
- [x] Persist best results, rewards, and **level unlocks** locally (`RoundArchive` / `StudentProgression`) and display them on the Adventure Map & Progress screens.
- [x] Support **Retry** and **Next Level** progression.
- [ ] Finalize client/adviser approval on provisional rules: point weights (`20/10/10`), star thresholds (`50/70/90`), unlock threshold (`70`), countdown duration (`120s`), and pause/background timer policy.
- [ ] Polish Final Review, Results/Rewards, Progress badges, and Adventure Map section seams against Stitch (Issue `#9`).

---

## 7. Customizable & Editable Sentences (Teacher Mode)

> *Client note: Sentences must remain editable/customizable inside the app—even after the initial sentences are supplied—so teachers can input new sentences and reuse SYNTAXTILES for other grammar topics and lessons.*

- [x] Offline local lesson repository (`LessonRepository`) and versioned `user://` storage (`VersionedStore`) supporting custom lessons separate from bundled `res://data/` lessons.
- [x] Deterministic structural validator (`ContentValidator`) to verify custom lessons before publishing (no runtime AI grading).
- [ ] **Build Teacher Mode UI** (Issue `#8`):
  - [ ] Create/edit/duplicate/archive custom lessons and levels inside the app.
  - [ ] Edit sentence text and automatically invalidate stale annotations until re-reviewed.
  - [ ] Author and edit Stage 1 clause keys, Stage 2 scoped component labels/alternatives, Stage 3 sentence structure, and stage justification questions/choices/hints.
  - [ ] Preview custom exercises through the student gameplay flow before publishing.
  - [ ] Publish custom lessons to `user://` so they appear alongside bundled lessons in Student Mode.

---

## 8. Visual Polish, Audio & Android Delivery

- [x] Colorful, student-friendly Emerald Meadows visual theme with looping animated background (swaying leaves/flowers/trees, grass breeze, sun glare, drifting leaves/butterflies/motes) and Reduced Motion support.
- [x] Responsive portrait & resizable-window layout checks (`VisualLayoutTest.gd`, 190/190 passing across 5 dimensions).
- [ ] Supply and wire licensed **fonts** (`Boogaloo`, `Capriola`, `Sometype Mono`) (Issue `#9`).
- [ ] Supply and wire approved **Music & SFX audio** assets to the existing Settings toggles/buses (Issue `#9`).
- [ ] Configure **Android export toolchain** (JDK, Android SDK/`adb`, Godot 4.6 Android export templates) and run physical Android device testing (Issue `#10`).
