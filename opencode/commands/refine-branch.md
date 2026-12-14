---
description: Review the current branch diff and plan concrete refinements using active skills and preferences
agent: plan
---

Review the current branch's changes (committed and uncommitted) against its base/default branch using `AGENTS.md`, `memory.md`, and active mode rules. Load and apply every relevant available skill (such as `code-style`, `testing-guidelines`, and language skills like `python`).

Use the read-only `@reviewer` subagent to read the full diff and the surrounding code it touches, and look for concrete improvements:
- Cut unnecessary abstractions, dead code, packages, or boilerplate.
- Tighten error boundaries, validation, edge cases, and resource cleanup.
- Drop redundant or mock-only tests in favor of meaningful tests at the lowest useful level.
- Make sure the *why* (intent) is clearly documented in the right docs, module docstrings, and concise comments on non-obvious code.

Present only concrete, high-signal refinements (separating must-fix issues from optional trims) as an implementation plan. If the current branch is part of a `gh stack` stack, compare against its stack parent and include running `gh stack rebase` after applying changes so the rest of the stack stays up to date. Do not edit files.

Target or additional focus: $ARGUMENTS
