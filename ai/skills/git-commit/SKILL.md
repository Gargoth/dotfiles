---
name: git-commit
description: Prepare cohesive staged Git commit slices and conventional messages without committing. Use when organizing pending changes into reviewable checkpoints.
compatibility: Requires Git (`git`).
---

# Smart Commit

Turn working-tree changes into a clear, reviewable sequence of conventional Git commits. Stage one logical slice at a time, then let the user review the handoff and create the commit.

## Workflow

1. Inspect all staged and unstaged changes and identify the cohesive slices that belong in separate commits.
   - Use real, independently understandable slices. Do not split changes into tiny commits just because they can be separated.
   - Keep the repo in a working, consistent state after each proposed commit.
   - Order the sequence so it tells the story of the completed work.
2. Pick the next slice and stage every file or hunk that belongs to it.
   - Include the whole slice, with its tests and docs when applicable.
   - Use partial-file staging when one file holds changes for more than one slice.
   - Review the staged diff to confirm it has only the intended slice and no unrelated changes.
3. Present a short review handoff:
   - `Commit`: conventional title based only on the staged diff.
   - `Summary`: what changed and why.
   - `Deferred`: related out-of-scope work and the later slice that handles it. Omit when none.
   - The summary is reviewer context, not the optional commit body. Base it on the staged diff; use remaining changes only to note deferred work.
4. Ask the user to review the handoff and create the commit.
   - End your reply with a direct request to review the proposed slices and create each commit in order; do not stop after only listing the slices.
   - Never run `git commit`. The user creates every commit unless explicitly delegated to you.
   - Stop and wait for the user after presenting the full handoff.
5. After the user commits, inspect the remaining changes and repeat from Step 2 until nothing is left.

## General Guidelines

- Do not add ads or promotional footers.
- Avoid vague titles like "update" or "fix stuff".
- Avoid overly long or unfocused titles.
- Keep body bullet points brief and high-level.

## Commit Message Format

```text
<type>(<scope>)!: <title>

<summary>

<footer>
```

- Title: lowercase, no period, max 50 characters
- Scope: optional, area affected
- Body: optional if the commit is self-explanatory
- Body: explain _why_ (not just _what_), in short prose or bullet points
- Body: note breaking changes if applicable
- Body: include issue references if applicable

### Allowed Types

| Type     | Description                           |
| -------- | ------------------------------------- |
| feat     | New feature                           |
| fix      | Bug fix                               |
| refactor | Code restructure (no behavior change) |
| test     | Adding or updating tests              |
| docs     | Documentation changes                 |
| chore    | Maintenance (tooling, deps)           |
| build    | Build system or external dependencies |
| ci       | CI configuration and scripts          |
| perf     | Performance improvements              |
| style    | Code formatting (no logic change)     |
