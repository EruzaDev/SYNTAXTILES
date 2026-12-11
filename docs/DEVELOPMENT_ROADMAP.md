# Development Roadmap

| Milestone | Scope | Exit evidence |
| --- | --- | --- |
| 00 - Foundation | Repository audit, docs, portrait shell, navigation boundary, smoke test | Complete; see `DEVELOPMENT_STATUS.md` |
| 01 - Content core | Four source-preserving JSON drafts, scoped/discontinuous models, validation, round contracts and local repository | Foundations implemented and tested; source annotations still need structured mapping and review workflow completion |
| 02 - Asset/UI foundations | Process approved art, reusable components, drag controller and development gallery | In progress: desktop checks pass; polish and Android device acceptance remain |
| 03 - Student round: clauses | Integrate Stage 1 tile input/feedback and mandatory justification with the round controller | Development preview and automated tests implemented; desktop mouse and Android device checks remain |
| 04 - Component identification | Stage 2 scoped spans, placement editing, feedback and mandatory justification | Development preview and automated checks implemented; real-device acceptance pending |
| 05 - Complete round | Stage 3, timer, review, configurable scoring, results, retry and local progress | Development preview and automated tests implemented; policy approval, visual and physical-device acceptance remain |
| Later - Teacher Mode | Lesson CRUD, annotation editor, validation, preview, publishing | Authoring/validation tests |
| 06 - Student Mode | Welcome, tutorial, lesson/map selection, progression, settings, dialogs and achievement views | Development implementation and automated checks; approved content/audio, visual and Android acceptance remain |
| 06.5 - Stitch fidelity | Audit/render each reference and Student Mode screen; reconstruct shared materials and correct responsive layouts | In progress: review `VISUAL_FIDELITY_AUDIT.md`; major differences, missing font/asset rights and physical-device checks remain |
| Later - Visual and accessibility polish | Licensed assets, audio, accessibility and responsive screens | Stitch comparison and device review |
| 07 - Android release | Shared toolchain, signing process, Android export, device matrix, handover | Reproducible signed release candidate |

Do not advance a milestone merely because UI appears usable. Required behavior, tests, documentation, and approval dependencies must all be resolved or recorded.

Corpus sign-off is a later release gate: prepare at least 60 justifications and obtain client/adviser approval of every analysis, choice, answer, explanation and hint. Play all approved exercises end-to-end on the actual student system before research release. Milestone names here are project-specific; the engineering document's Phase 04/07/08 labels refer to component interactions, teacher editing and corpus acceptance respectively, and must not be assumed to match this table's numbering.
