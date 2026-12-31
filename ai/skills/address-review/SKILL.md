---
name: address-review
description: Address pasted review comments (for example `## Session:` or `## Local tuicr Comments` blocks, "I reviewed your code", or human review feedback) by fixing cited issues and propagating the same rule through the branch and, when stacked, every affected layer. Use for implementing review feedback; use `/copilot-triage` for read-only GitHub Copilot triage.
---

# Address Review

Apply the user's review comments, then look for the same issue elsewhere in the current branch and in the active PR stack.

## Follow the comment

1. Verify every comment against the current code and surrounding context.
2. Sort comments into valid fixes, decisions needed, questions, and noise. Answer questions and briefly explain dismissed noise.
3. Apply the smallest fix that matches the comment and the repo's guidance. Load relevant skills (`code-style`, `testing-guidelines`, language skills, and `simplify-language` for text).
4. Update related tests and docs so they match the change.
5. Stop for ambiguous comments, behavior-changing choices, or conflicts.

## Propagate the same rule

- Look for the same issue in sibling code, callers, tests, and docs on the current branch. Apply the fix wherever the same rule clearly fits, even where the user did not comment.
- If the current branch belongs to a stack (`gh stack` when available, otherwise the local branch chain against the base), check every affected layer. Apply the same fix to each layer that has the same issue.
- In `build` mode, propagation across the active stack and any needed `gh stack rebase` count as approved when this skill is invoked. Follow the global Git and worktree rules.
- Do not expand into unrelated cleanup. Report cases that are uncertain, change behavior, or fall outside the active stack instead of guessing.

## Mode behavior and output

- In `plan` mode: return a complete triage and fix plan with every affected branch or layer and file. Do not edit files or change Git state.
- In `build` mode: apply the fixes, run the relevant checks, and stop before remote writes. If a conflict or decision blocks the work, stop and report it.
- End with a per-branch summary: fixes at the commented location, fixes propagated elsewhere, skipped items or decisions, and checks run.
