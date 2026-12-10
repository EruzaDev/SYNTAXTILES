# Game Design Baseline

## Round state machine

```text
Welcome -> active Stage 1 -> required Justification 1
        -> locked Stage 2 -> required Justification 2
        -> locked Stage 3 -> required Justification 3
        -> Final Review -> finalize once -> Results
```

An incorrect justification remains in the same justification state, records the retry, and displays the authored hint. A timeout, exit, duplicate event, or background transition must not finalize twice or award completion rewards.

## Input and feedback

Primary input is a lifted drag-and-drop tile; a tap-to-select/tap-to-place path must produce the same gameplay command. Stage 2 permits contiguous spans and multiple linked segments for one assignment, scoped overlapping annotations, repeated role labels, replacement, undo, and reset until submission. Correct feedback combines color with text/icon state; errors shake briefly and corrected answers appear only after original attempts are recorded.

## Visual interaction contract

Tiles must read as dimensional ceramic pieces and slots as recessed surfaces. A dragging tile is elevated, scaled slightly, warmly outlined, and snapped into a valid target. Generic flat controls are not production replacements for approved art.

## Content integrity

An active round uses an immutable snapshot of the selected published exercise and its scoring configuration. Corrections are display data, never replacements for original submissions. The provisional score rules are documented in `REQUIREMENTS.md`; they are not research-approved measurement rules.

## Stage 1–2 development preview

`res://tools/preview/Stage1Preview.tscn` runs the synthetic fixture through Stages 1 and 2. A valid clause drop checks the original answer, gives feedback, shows corrections, and requires reasoning. Stage 2 allows scoped token selection and physical label placement, without grading until Submit; its mandatory justification locks the stage and displays a Stage 3 entry placeholder. The fixture and its reasoning are development drafts, not adviser-approved learning content. The normal Start Game route still reports that no lesson is published. Active-lesson selection and the full student flow remain to be implemented.
