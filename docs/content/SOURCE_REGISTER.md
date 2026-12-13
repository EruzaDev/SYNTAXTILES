# Client corpus source register and review queue

The primary educational reference is `source/sentences.docx`, a byte-identical copy of the supplied master retained at `../sentences/sentences.docx`. SHA-256: `a9dbc420df85af84c18e8cba40feb1871b39687acc2de090ae6b1316e2c3940c`. Preserve both files; do not alter wording or analyses to fit an implementation. The engineering reference is `../Soft Eng/SYNTAXTILES_Software_Engineering_Documentation_v0.2.docx`, sections 10, 12 and Appendix C.

Phase 00 registered 20 source exercises. Phase 01 has transcribed all 20 sentence texts, token offsets and verbatim analysis paragraphs into non-playable JSON drafts; structured grammatical mapping and approval remain outstanding. The following identifiers are reserved permanently: IDs 01–20 follow source order, including the unnumbered first Inquiry sentence as 06. They are not evidence of content approval.

| Lesson ID | Source topic | Exercise ID and source structure |
| --- | --- | --- |
| `lesson-request` | Letter of Request | `ex-01` simple; `ex-02` compound; `ex-03` complex; `ex-04` compound; `ex-05` compound-complex |
| `lesson-inquiry` | Letter of Inquiry | `ex-06` simple; `ex-07` simple; `ex-08` complex; `ex-09` compound-complex; `ex-10` compound-complex |
| `lesson-complaint` | Letter of Complaint | `ex-11` simple; `ex-12` compound; `ex-13` complex; `ex-14` compound; `ex-15` compound-complex |
| `lesson-application` | Letter of Application | `ex-16` simple; `ex-17` compound-complex; `ex-18` complex; `ex-19` compound-complex; `ex-20` compound-complex |

Source structural totals: 5 simple, 4 compound, 4 complex and 7 compound-complex. Proposed four lessons and five levels each are configuration, not a hardcoded restriction; grouping and progression need approval.

## Review queue

- `ex-02`, `ex-15`: two explicit `O/Complement` labels; preserve them literally, and request an approved role or approved alternatives. Do not automatically accept both.
- `ex-07`, `ex-10`, `ex-11`: source modifiers need attachment and scoring decisions; `ex-06`, `ex-08`, `ex-13`, `ex-18` include complements of other phrases or adjectives.
- `ex-02`, `ex-04`, `ex-08`, `ex-13`, `ex-15`, `ex-18`: non-finite/infinitive scopes; `ex-05`, `ex-08`, `ex-09`, `ex-17`, `ex-19`, `ex-20`: nested noun or relative clauses require scope review.
- `ex-07` and `ex-10`: source verb groups can be discontinuous in sentence order. Verify token boundaries without expanding the answer to unrelated words.
- Review all quoted clause boundaries and punctuation against original sentences, overlaps, role repetitions, and any candidate alternatives. Preserve discrepancies as source annotations until resolved.

At least two explicit ambiguous labels are identified; the total number of individual unresolved annotations is **not yet determined**. All 20 source analyses remain pending adviser review. Document each issue with exercise ID, original label and text, source location, issue type, reviewer decision, reviewer identity, date and reviewed version. A decision must not silently rewrite the archived source.

## Justification review workflow

The source document supplies no complete multiple-choice justification sets. The game draft now contains **60 proposed questions** (20 exercises × 3 stages), but none has been approved. For each exercise and stage, track a stable question ID, draft question, choices and distinct distractors, proposed correct choice, explanation, educational hint, scope, author, review status, reviewer, decision date and approved content version. Drafts, including generated drafts, are unapproved until the client or subject adviser approves their full contents and accepted answer. Revision after approval returns the affected item to review. Record approval separately from syntactic validation; publishing is blocked by missing, unreviewed or unresolved items.

Four debug-only packages under `syntaxtiles/data/lessons/business_letters/` retain every original analysis paragraph. They restore the `ex-07` verb as two token ranges and explicitly mark the `ex-02` and `ex-15` Object candidates as the source's ambiguous `O/Complement`. Every exercise remains flagged for review; additional missing nested analyses are listed in the affected exercise records. The user confirmed on 2026-12-13 that no adviser has approved the material.
