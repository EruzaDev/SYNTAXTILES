# SYNTAXTILES Agent Instructions

## Required reading and scope

Before modifying code, read `README.md`, `DESIGN.md`, `docs/REQUIREMENTS.md`, `docs/ARCHITECTURE.md`, and `docs/DEVELOPMENT_STATUS.md`. Read the relevant content and art documents before touching gameplay, lessons, or UI. Inspect `git status --short` first and preserve every existing change that is not yours.

Implement one agreed milestone at a time. Do not begin later gameplay, Teacher Mode, online features, or broad refactors while the current milestone is incomplete. Keep changes focused; respect existing module ownership and public interfaces.

## Visual and content rules

The latest approved files under `Design/stitch/` and the original art under `Assets/` are the visual source of truth. Do not replace approved game art with generic cards, chips, web views, or placeholder production UI. Do not move, overwrite, recompress, or delete original art without explicit approval. Inspect the filesystem before asserting an asset exists.

Researchers and the thesis adviser own grammar-answer approval. Never invent answer keys, explanations, or a large validated corpus. Keep development fixtures clearly marked and unpublished. Preserve original attempts separately from corrected feedback.

## Engineering rules

- Use reusable Control scenes and components; keep UI, state flow, validation, scoring, persistence, audio/settings, and teacher editing separated.
- Prefer typed GDScript where practical. Keep game logic testable without visual scenes and use explicit signals at UI boundaries.
- Do not introduce Firebase, Flutter, React, webviews, a backend, runtime AI grading, paid services, or new dependencies without approval.
- Store bundled lessons under `res://data/`; keep player and teacher data in `user://`; version schemas and use stable IDs.
- Never commit secrets, private signing keys, generated Android signing material, or personal student data.
- Never discard another developer's uncommitted work.
- Follow the engineering document's Git workflow: `main` is reviewed stable release, `develop` is integration, and focused feature branches use reviewed pull requests. Keep commits small and verified; coordinate merges and avoid shared long-lived feature branches.

## Quality and handoff

Add or update tests for behavior changes. Run relevant available tests and report actual commands and results; never claim an unexecuted check passed. Record manual verification needs and known issues in `docs/DEVELOPMENT_STATUS.md`. Update that file after every completed milestone.
