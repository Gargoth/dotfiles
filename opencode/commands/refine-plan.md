---
description: Review and tighten the current plan using active skills and preferences
agent: plan
---

Review the current plan once more against `AGENTS.md` and active mode rules. Load and apply every relevant available skill (such as `code-style`, `testing-guidelines`, and language skills like `python`).

Use the read-only `@reviewer` subagent (passing the current plan and relevant file paths) to look for concrete improvements:
- Cut unnecessary abstractions, packages, or boilerplate.
- Tighten error boundaries, validation, and resource cleanup.
- Drop redundant or mock-only tests in favor of meaningful tests at the lowest useful level.
- Make sure the *why* (intent) is clearly documented in the right docs and module docstrings.

Summarize the concrete changes you made, then end with the complete updated plan rather than only the delta.

Additional focus: $ARGUMENTS
