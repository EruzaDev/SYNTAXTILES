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

Each exercise must retain a stable `exercise_id`, exact source sentence and source references, token list, scoped clause and component analyses, source structure, and three justification objects. Align with the engineering document: tokens have stable IDs, exact text and character offsets; spans are ordered lists of zero-based, end-exclusive `[start, end)` token ranges. One role can have multiple ranges. Repeated roles remain separate assignments. This is a planned format, not an implemented schema.

```json
{
  "exercise_id": "exercise-example",
  "sentence": "Example content is not approved.",
  "tokens": ["Example", "content", "is", "not", "approved", "."],
  "clauses": [{ "id": "clause-1", "kind": "independent", "ranges": [[0, 6]] }],
  "stage_1_answer": "independent",
  "components": [{ "id": "component-1", "role": "S", "ranges": [[0, 2]] }],
  "structure": "simple",
  "justifications": []
}
```

The example is schema-shaped only, has incomplete components/justifications, and must never be published.

## Validation rules

- Package, lesson, exercise, clause, component, and choice IDs are unique and stable.
- Sentence tokenization and character offsets reproduce the exact source text; each range has `0 <= start < end <= token_count` and ordered non-overlapping segments within a span.
- Normal complete-sentence challenges contain at least one independent clause.
- Stage 1 answer agrees with authored clause classification; structure is one of `simple`, `compound`, `complex`, or `compound_complex`.
- Every stage has one deterministic authored multiple-choice justification with one valid correct choice and nonempty feedback/hint.
- Sentence edits invalidate all dependent annotations and return the exercise to draft.
- Only a fully validated, adviser-reviewed lesson can become `published`.

Runtime attempt records reference the immutable lesson/exercise version and preserve original submissions, correction output, each justification attempt, elapsed time, score-policy version, completion state, score, and stars separately.

## Source fidelity and review

Represent scopes with stable IDs, parent IDs, kind, finite/non-finite subtype, and ranges; clause, phrase and component annotations reference scopes. Allow overlap across scopes and explicitly approved same-scope exceptions; flag accidental duplicates or conflicts. Preserve literal source labels including `O/Complement`, modifiers, attachment, quoted text and punctuation independently of scoring roles. Never convert ambiguity into accepted alternatives automatically. Record source section, sequential source ID, document hash, and review issues. Each alternative must have an explicit approval record.

Maintain editable draft versus publishable validation separately: drafts preserve incomplete or unresolved content and report issues, while publication requires approved annotations and three approved complete justifications. Each justification has stage, stable ID, choices, correct choice, explanation, hint, reviewer/date/version and approval state. Text or relevant annotation edits invalidate dependent reviews. A separately approved fragment ruleset is required for dependent-only challenges. Version lesson packages and define explicit migrations before changing range semantics in any persisted package.
