---
description: Review a PR stack per commit for bugs, standards, and line-count trims
agent: plan
---

Review the PR stack before manual review: $ARGUMENTS
(If no target was given, review the current branch's stack against the default branch.)

1. Inspect the stack structure (`gh stack` when available, otherwise `git log --oneline <base>..HEAD`).
2. Load `code-style`, `testing-guidelines`, and any relevant language skill (such as `python`), and apply the repo's `AGENTS.md` and `memory.md`.
3. Spawn parallel read-only `@general` subagents, one per commit or PR layer, to check:
   - Correctness, edge cases, error handling, and trust boundaries.
   - Adherence to repo standards, loaded skills, and concise what/why comments on non-obvious code.
   - Line-count trims: dead code, unnecessary abstractions, redundant test scaffolding, and overlapping tests.
4. Combine the results into one concise report grouped by commit/PR layer, separating must-fix issues from optional trims, and propose an implementation plan. Do not edit files.
