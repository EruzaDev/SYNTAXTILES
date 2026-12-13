# Requirements Baseline

## Product boundary

SYNTAXTILES is an offline, single-player Android portrait game for Grade 7 students and English teachers. It teaches clause classification, syntactic components, and sentence structures through physical tile interactions. Teacher-authored local content must be deterministic; AI must never evaluate learner answers at runtime.

The client brief and `SYNTAXTILES_Software_Engineering_Documentation_v0.2.docx` govern behavior. The Stitch frames and approved art govern appearance. Conflicts need client/adviser resolution.

## Core learning flow

1. Welcome exposes Start Game, How to Play, Teacher Mode, and the adventure map.
2. Stage 1 records the first clause answer before feedback, then requires an authored justification.
3. Stage 2 permits repeated S/V/O/C/A labels and phrase spans, supports undo/reset before submit, records the original assignments, then requires a justification.
4. Stage 3 records the original sentence-structure answer before feedback, then requires a justification.
5. Final Review shows original attempts, corrections, justification history, time, and completion. Stop the countdown when the final justification succeeds; time spent reviewing does not count toward elapsed time. Finalization must occur exactly once.

## Content and safety constraints

- The source corpus is registered in `docs/content/SOURCE_REGISTER.md`: 20 exercises across four formal-letter topics. Its wording and original analyses are authoritative source records, not automatically approved answer keys.
- Present the initial business-letter material as one continuous 20-level lesson: five exercises per topic in source order, with one sentence per level. Map positions 21–30 have no authored sentence and must be identified as future content. Teacher-created lessons remain possible without rebuilding the app.
- Preserve nested/non-finite scopes, repeated roles, discontinuous segments, cross-scope overlap, source modifiers, ambiguous labels and explicitly approved alternatives. Stage 1 and Stage 3 sentence boards fit the full sentence without scrolling by resizing text and adjusting the board; Stage 2 supports wrapping and scrolling for word selection.
- Track at least 60 stage-specific justification questions; no generated or authored question, choice, answer, hint or explanation is publishable without client/adviser approval.
- A normal complete-sentence exercise needs at least one independent clause. Dependent-only fragments require an explicitly approved compatible rule set.
- Author accepted alternatives rather than inferring them.
- Changing sentence text invalidates its annotations until reviewed.
- Lessons cannot publish with incomplete sentence, clause, component, structure, or justification data.
- Do not collect unnecessary student personal information.
- Bundled content belongs in `res://data/`; custom content, progress, and settings belong in `user://`.

## Proposed rules awaiting client approval

| Rule | Proposed default |
| --- | --- |
| First-correct gameplay stage | 20 points each |
| First-correct justification | 10 points each |
| Completed-round bonus | 10 points |
| Maximum | 100 points |
| Stars | 50 / 70 / 90 for one / two / three |
| Level unlock | completed round with at least 70 points |
| Timer | one configurable countdown, proposed example 120 seconds |
| Pause/background behavior | pending one consistent approved policy |

## Phase 00 acceptance evidence

- Portrait viewport target: 390 x 844 logical pixels with canvas-item stretch and portrait orientation.
- Compatibility renderer selected.
- Main boot scene and navigation shell parse, instantiate, and run under Godot 4.6 headless mode.
- No gameplay, scoring, Teacher Mode, or content publication is represented as complete.
