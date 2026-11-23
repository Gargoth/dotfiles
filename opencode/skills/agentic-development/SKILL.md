---
name: agentic-development
description: Take goals through clarification, local PR-layer planning, implementation, review checkpoints, and PR drafts. For existing-branch splits, use split-branch-stack with this skill's reviews and drafts.
compatibility: Requires Git and gh stack. Does not publish by default.
---

# Agentic Development

Take a goal and proposed approach through clarification, implementation, a locally reviewed PR stack, and evidence-based PR drafts. If the approach is unclear, inspect the repository, propose the smallest viable direction and tradeoffs, and ask focused questions. Do not start implementation while a material decision is unresolved.

## Skills and routing

- For code work, load `ponytail`, `code-style`, and `testing-guidelines`. Follow repository test requirements and keep tests meaningful.
- Load `write-pr` for PR titles and descriptions. Load `git-commit` for staged handoffs when local commits are not delegated.
- For an existing source branch, `split-branch-stack` owns proposal, approval, and Git operations. Add this skill's review checkpoints and PR drafts; do not rewrite the source or run `gh stack rebase` on that route. Include a proposed PR title per layer in the split proposal.
- For new work on a branch with existing commits, confirm the branch is the intended base and preserve its commits.

## Workflow

1. Read repository instructions and relevant code. Check callers, tests, configuration, local base, and worktree. Preserve existing work. Use local `main` unless the user names another base. Never fetch to update it.
2. Record the goal, acceptance criteria, constraints, behavior, and risks. Clarify material uncertainty with the user.
3. Propose the fewest useful PR layers. One PR is fine for a cohesive change. For each layer, specify its purpose, PR title, branch/base, exact scope and dependencies, exclusions, and validation. Assign each change to exactly one PR. If a file spans layers, state hunk ownership.
4. Run the planning review checkpoint, address supported findings, then get explicit plan approval before changing code or Git state. State whether local commits are delegated. Re-approve material changes to PR scope, order, or boundaries.
5. Implement one layer at a time. Follow repository format, lint, type, and test requirements. Keep changes within the approved scope. Commit only when explicitly delegated. Otherwise, use `git-commit` to stage and hand off the slice; after the user commits, verify it matches the handoff and review that commit range.
6. Create the first branch from the approved local base. Review each layer before proceeding to the next. After the first passes review, register it with `gh stack init`; after each later layer passes review, create the next branch on top with `gh stack add`. Verify parentage locally. These commands may contact GitHub, so follow Remote safety. Verify that every layer contains only its approved scope and the cumulative stack covers the goal.
7. If a lower-layer fix leaves descendants stale in a new-work stack, review the fixed layer, then run `gh stack rebase --no-trunk` and re-review affected layers. This may contact GitHub and rewrite the whole registered stack. Do so only with authorization for the remote read and rewrite. Get separate rewrite authorization for user-created commits. For source-branch splits, follow `split-branch-stack` instead.
8. Use `write-pr` to draft each PR description from its actual diff, checks, and stack position. Keep the approved PR title. Before handoff, run the final stack review and give the user the branches, purposes, drafts, checks, review results, and limitations.

## Review checkpoints

Use the `@general` subagent for a read-only review at planning, after each PR layer, and on the complete stack before handoff or publication. Pass the plan at planning, the branch with its previous layer's tip as `Base` and current tip as `Head` for layer reviews, and the local base/top tips plus per-layer results for the final review. Review exactly the supplied range, connected code, and relevant context for concrete bugs, security and data-loss risks, edge cases, compatibility, and test gaps. For plans, review the plan against the repository without treating an empty diff as implementation evidence. Verify findings and record the resolved target, range, and checks actually run. Use `request changes` for supported blockers, `needs investigation` for unresolved uncertainty, and `approve` when no blocker remains.

Fix supported blockers and clear in-scope issues. Treat non-blocking suggestions as optional unless the user asks to address them. After making fixes, run one focused follow-up with the prior report and dispositions. If blockers remain, the verdict is `needs investigation`, or scope must change, stop and ask the user instead of starting an open-ended review loop. If the review target cannot be resolved locally, ask the user for the correct target; do not guess or contact a remote without authorization.

## Remote safety

- Keep work local by default. Remote reads—including `gh stack` and `write-pr` lookups—need explicit authorization. `GH_STACK_NO_UPDATE_NOTIFIER=1` suppresses update checks, not GitHub API calls.
- Never write remotely until the user has reviewed the local changes, the final review has no unresolved blockers (or the user accepts them), and the user explicitly authorizes that write. Recheck branch tips against the reviewed stack immediately before writing.
- Prefer giving the user the publishing command, such as `gh stack submit`, which pushes branches and creates or updates PRs. Follow `split-branch-stack`'s stricter rule and leave publication to the user on that route.
- Drafting PR text does not authorize creating or editing a GitHub PR. Ask before any remote lookup or change.
