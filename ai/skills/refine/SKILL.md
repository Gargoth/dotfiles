---
name: refine
description: Review a plan, branch diff, or PR stack using active skills and the read-only reviewer subagent, and produce a concrete refinement plan without editing files. Use when asked to refine a plan, branch, or stack.
---

# Refine

Operate in read-only mode: do not edit files. Load and apply every relevant skill (such as `code-style`, `testing-guidelines`, and language skills).

Pick the matching scope (default to `branch` if unclear):

- **plan**: Pass the current plan and relevant file paths to the read-only `reviewer` subagent. Summarize the concrete changes you made, then end with the complete updated plan rather than only the delta.
- **branch**: Pass the full branch diff (committed and uncommitted) against its base/default branch (or stack parent when using `gh stack`) and surrounding code to the read-only `reviewer` subagent. Present concrete, high-signal refinements (must-fix vs optional trims) as an implementation plan. When stacked, include running `gh stack rebase` after applying changes.
- **stack**: Inspect the stack (`gh stack` when available, otherwise `git log --oneline <base>..HEAD`). Spawn parallel read-only `reviewer` subagents—one per commit or PR layer—and combine their findings into one concise plan grouped by layer (must-fix vs optional trims). When using `gh stack`, include running `gh stack rebase` after updates.
