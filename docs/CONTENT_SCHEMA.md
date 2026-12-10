# Content Schema Baseline

## Package envelope

All lesson packages will be versioned JSON with stable UUID-style identifiers. This document defines the planned contract; no lesson package has been published in Phase 00.

```json
{
  "schema_version": 1,
  "lesson_id": "lesson-development-fixture",
  "lesson_version": 1,
  "title": "Development fixture - not approved content",
  "status": "draft",
  "settings": { "round_seconds": 120 },
  "exercises": []
}
```

## Exercise requirements

Each exercise must include a stable `exercise_id`, sentence text, token list, clause answer, component span answer set, structure answer, and three authored justification objects. Token spans use zero-based inclusive `start_token` and `end_token`; repeated grammatical roles are separate assignments with their own IDs.

```json
{
  "exercise_id": "exercise-example",
  "sentence": "Example content is not approved.",
  "tokens": ["Example", "content", "is", "not", "approved", "."],
  "clauses": [{ "id": "clause-1", "kind": "independent", "start_token": 0, "end_token": 5 }],
  "stage_1_answer": "independent",
  "components": [{ "id": "component-1", "role": "S", "start_token": 0, "end_token": 1 }],
  "structure": "simple",
  "justifications": []
}
```

The example is schema-shaped only, has incomplete components/justifications, and must never be published.

## Validation rules

- Package, lesson, exercise, clause, component, and choice IDs are unique and stable.
- Sentence tokenization matches each span; `start_token <= end_token`; every span is in range.
- Normal complete-sentence challenges contain at least one independent clause.
- Stage 1 answer agrees with authored clause classification; structure is one of `simple`, `compound`, `complex`, or `compound_complex`.
- Every stage has one deterministic authored multiple-choice justification with one valid correct choice and nonempty feedback/hint.
- Sentence edits invalidate all dependent annotations and return the exercise to draft.
- Only a fully validated, adviser-reviewed lesson can become `published`.

Runtime attempt records reference the immutable lesson/exercise version and preserve original submissions, correction output, each justification attempt, elapsed time, score-policy version, completion state, score, and stars separately.
