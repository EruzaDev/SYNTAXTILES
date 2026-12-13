# Game Design Baseline

## Round state machine

```text
Welcome -> active Stage 1 -> required Justification 1
        -> locked Stage 2 -> required Justification 2
        -> locked Stage 3 -> required Justification 3
        -> Final Review -> finalize once -> Results
```

An incorrect justification remains in the same justification state, records the retry, and displays the authored hint. A timeout, exit, duplicate event, or background transition must not finalize twice or award completion rewards.

Each justification shuffles its displayed choices when opened and assigns A/B/C to the shuffled order. The original choice IDs and correct-answer key remain unchanged; the order stays fixed during retries for that question.

Timeouts and results below the unlock threshold with no available next level request the loss/retry sound. A passing result or a result with an already accessible next level requests the finish sound. Each attempt requests its result sound once, honoring the existing SFX settings.

## Input and feedback

Primary input is a lifted drag-and-drop tile; a tap-to-select/tap-to-place path must produce the same gameplay command. Stage 2 permits contiguous spans and multiple linked segments for one assignment, scoped overlapping annotations, repeated role labels, replacement, undo, and reset until submission. Correct feedback combines color with text/icon state; errors shake briefly and corrected answers appear only after original attempts are recorded.

## Visual interaction contract

Tiles must read as dimensional ceramic pieces and slots as recessed surfaces. A dragging tile is elevated, scaled slightly, warmly outlined, and snapped into a valid target. Generic flat controls are not production replacements for approved art.

## Content integrity

An active round uses an immutable snapshot of the selected published exercise and its scoring configuration. Corrections are display data, never replacements for original submissions. The provisional score rules are documented in `REQUIREMENTS.md`; they are not research-approved measurement rules.

## Stage 1–3 development preview

`res://tools/preview/Stage1Preview.tscn` runs the synthetic fixture through three stages, mandatory reasoning, review, results and retry. The score uses provisional configurable defaults: 20 points for each initially correct stage, 10 for each first-correct justification and 10 for completion; the displayed accuracy is initially correct stages divided by three. Stars default to 50/70/90 points and a new level unlocks at 70 points. Preview attempts are stored in a separate development namespace. The fixture and its reasoning are development drafts, not adviser-approved learning content. The normal Start Game route still reports that no lesson is published.

The one countdown continues through gameplay and justifications, then stops when the final justification succeeds. Final Review displays the frozen remaining time; review time does not count toward the attempt's elapsed time. A justification submitted after expiry still times out. The provisional defaults pause the countdown on the manual Pause control and continue it while backgrounded; `settings.timer_policy.pause_on_pause` and `pause_in_background` may change these. Pause is unavailable during the mandatory modal. Background behavior on real Android devices needs verification and policy approval.

## Student navigation

Start Game opens the current playable exercise of the active approved lesson. The adventure map is generated from lesson levels and stable-ID progress; selecting an unlocked level opens a preview and permits replay. All exercises within a level must reach the configured unlock score before the next level is available. Previously earned unlocks and best results remain on replay. Each map section uses the supplied winding-path art, separate numbered nodes and star labels, and optional lesson-authored `map_anchor_points`. The debug-only Explore Student Mode route uses the synthetic fixture and a separate save namespace.

Provisional badge rules selected by the user: First Steps for completing a level, Lesson Complete for completing every level in a lesson, and Level Master for earning three stars on every exercise in one level. The badge catalog and icons are configured in `syntaxtiles/data/rewards/badges.json`. Awards are per lesson, saved with progress, remain earned after replays or lesson extensions, and are shown on the results and Progress & Badges screens. These thresholds are provisional, not claims of client/adviser approval.

Music and sound options are persisted and apply to `Music`/`SFX` buses if supplied. No approved audio files currently exist. Reduced motion suppresses tile tweens and result particles; large text enlarges gameplay sentence text. Other timer policy details and research content still require client or adviser approval.
