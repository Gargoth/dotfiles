---
name: copilot-triage
description: Fetch and triage Copilot review comments on a PR or stack against the actual codebase. Use when asked to review, triage, or respond to Copilot PR comments.
---

# Copilot Triage

Operate in read-only mode: do not edit files or post/resolve comments on GitHub without explicit approval. If no target PR or stack is given, use the open PR(s) for the current branch or stack via `gh`.

1. Fetch review comments and threads with `gh` (delegate multi-PR fetching to a read-only subagent when reviewing a stack).
2. Check every comment against the actual code in the repo; never accept a suggestion at face value.
3. Group findings into:
   - **Valid - fix**: real bugs, missing edge cases, or clear improvements (`file:line` + one-line fix).
   - **Decisions needed**: trade-offs or scope calls requiring a user decision, with a short recommendation.
   - **Noise / dismiss**: false positives, nitpicks that conflict with repo rules, or out-of-scope suggestions, with a one-line reason.
