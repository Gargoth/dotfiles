---
description: Review a PR stack per commit/layer and plan concrete refinements using active skills and preferences
agent: plan
---

Inspect the current PR stack (`gh stack` when available, otherwise `git log --oneline <base>..HEAD` against the default branch) using `AGENTS.md`, `memory.md`, and active mode rules. Load and apply every relevant available skill (such as `code-style`, `testing-guidelines`, and language skills like `python`).

Spawn parallel read-only `@reviewer` subagents, one per commit or PR layer, to read each layer's diff and surrounding code and look for concrete improvements:
- Cut unnecessary abstractions, dead code, packages, or boilerplate.
- Tighten error boundaries, validation, edge cases, and resource cleanup.
- Drop redundant or mock-only tests in favor of meaningful tests at the lowest useful level.
- Make sure the *why* (intent) is clearly documented in the right docs, module docstrings, and concise comments on non-obvious code.

Combine the findings into one concise implementation plan grouped by commit or PR layer, separating must-fix issues from optional trims. When using `gh stack`, include running `gh stack rebase` after updating layers so the rest of the stack stays up to date. Do not edit files.

Target or additional focus: $ARGUMENTS
