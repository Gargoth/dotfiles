---
name: agentic-development
description: Take new goals through clarification, local PR-layer planning, implementation, review checkpoints, and PR drafts, or split an existing branch into a reviewed local gh stack of focused branches and commits based on main. Use for broad, ambiguous, or multi-step feature requests that need planning and PR handoff, even when the workspace is not yet a Git repository.
compatibility: Requires Git and gh stack. Does not publish by default.
---

# Agentic Development

Deliver a locally reviewed `gh` PR stack and evidence-based PR drafts—either from a new goal (Route A) or by splitting an existing source branch (Route B).

## Shared Rules

- **Required skills**: Load `code-style`, `python` (for Python), and `testing-guidelines` for code work; `write-pr` for PR titles and descriptions; `git-commit` for staged handoffs when local commits are not delegated.
- **Local base**: Default to local `main` as-is unless the user names another base. Never fetch or pull to update it, and do not assume local `main` matches `origin/main`. If local `main` is missing, stop and ask the user to make it available locally.
- **Preserve existing work**: Never discard uncommitted user work (stop and ask unless explicitly included), overwrite existing branches, delete branches except under the global disposable-branch rule, install `gh` extensions or tools automatically, or expose credentials, tokens, or remote URLs unnecessarily. Work on `main` in the main checkout; use session-owned worktrees for other branches instead of switching, stashing, or editing the main checkout.
- **Conventional Commits**: Every proposed and created commit must use `<type>(<optional-scope>): <description>` (`feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `build`, `ci`, `perf`, `style`, with `!` or `BREAKING CHANGE:` when breaking). Rewrite non-compliant source messages instead of keeping them as-is.
- **Explicit approval**: Never change code or Git state before explicit approval covering branch names, PR/commit titles, full scope, exclusions, validation, and (on Route A) whether local commits are delegated. Once the user approves a stated plan or scope, proceed without asking again. An explicit request to commit and push delegates those actions without another approval, subject to the plan and review gates. Do not proceed on vague replies like "looks good" without an identified proposal. Get fresh approval if titles, branch names, scope, order, grouping, or patches change.
- **Remote safety**: Keep work local by default. An explicit request to push, including one made before final review, approves a normal push of the current branch or `gh stack push` for the reviewed stack without asking again, including its lease-protected branch updates. Push only after final review. A request to open a PR is not an explicit push request; ask approval for the push and PR together, listing actions, branches, push method, and exact text. Other remote writes (including standalone force-pushes, creating/editing PRs, and `gh stack submit`/`link`/`sync`) require explicit approval listing the actions, branches, push method, and exact text. Drafting PRs never authorizes remote writes.

## Route A: New Work (Goal -> PR Stack)

1. Read repo instructions, relevant code, callers, tests, config, local base, and worktree state. If starting on a branch with existing commits, confirm it is the intended base and preserve its commits.
2. Write down the goal, acceptance criteria, constraints, behavior, and risks. If the approach is unclear, propose the smallest workable direction with tradeoffs and ask focused questions; do not start while a key decision is unresolved.
3. Plan the PR structure:
   - Prefer smaller, focused PRs over fewer large ones; make independent changes standalone instead of forcing them into a stack (without splitting inseparable changes).
   - For each layer specify purpose, PR title, branch/base, exact scope and dependencies, hunk ownership for shared files, exclusions, and validation. Assign each change to exactly one PR.
   - In stacked-branch plans, distinguish fixes inherited through rebasing from separate changes needed on specific branches (avoid vague "on each branch" wording).
   - Pull test-runner prerequisites forward with the first affected tests so intermediate layers do not temporarily break or worsen testing.
4. Run the planning review checkpoint, address supported findings, and get explicit plan approval before editing code or Git state.
5. Treat stack order as review order, not a serial build order: build independently testable non-`main` layers in parallel session-owned worktrees. Keep each layer within approved scope and meeting repo format, lint, type, and test checks. Commit only when delegated; otherwise use `git-commit` to stage and hand off, and verify the user's commit matches before reviewing. If a layer is blocked, keep requested deliverables in the agreed stack and isolate the blocker instead of dropping the deliverable or blocking unrelated work.
6. Review each layer once ready, then assemble the stack in review order from the approved local base (registering it with `gh stack init`, or extending sequentially with `gh stack add`). Verify local parentage, per-layer scope, and combined coverage.
7. If a lower-layer fix leaves later layers out of date, review the fixed layer, then run `gh stack rebase --no-trunk` and re-review affected layers. Get explicit approval before rewriting user-created commits.

## Route B: Split Existing Branch (Local `gh` Stack)

Keep construction and verification offline. Leave the source branch untouched; never rewrite it or run `gh stack rebase`.

### Phase 1: Read-Only Proposal

Use read-only Git commands only (`status`, `branch`, `log`, `show`, `diff`, `merge-base`, `diff-tree`). Do not change refs, reflogs, index, working tree, or remote state.

1. Ask for missing inputs: source branch, base (default local `main`), optional branch prefix/naming convention, and current vs. separate worktree.
2. Verify `gh stack` is installed and supports `gh stack init`; stop and explain if unavailable.
3. Read repo instructions. Verify source and base exist locally; record tips, merge base, and whether source descends from base. Require a clean worktree and index unless uncommitted changes were explicitly included.
4. Inspect all source-only commits (titles, bodies, patches) for dependencies, generated files, migrations, API boundaries, tests, mixed concerns, and Conventional Commit compliance.
5. Propose the fewest independently reviewable layers (keep tests and docs with their behavior) plus a PR title per layer. Keep coherent commits intact where possible; specify exact file/hunk selections for mixed commits (never claim mixed commits can be cherry-picked unchanged). Pick unique ordered branch names (e.g., `<prefix>/01-<slug>`) verified against local refs.
6. Run the planning review checkpoint on the proposal, then present it in this format (omit full diffs unless requested; if requested, show complete patches in chat sections or an agreed temp-dir file without abbreviating):

```markdown
## Proposed local stack

Base: `main` at `<short-sha>` | Source: `<source>` at `<short-sha>`
`main` -> `<branch-01>` -> `<branch-02>`

### 1. `<branch-01>` — PR: `<proposed PR title>`
- Purpose: <why this layer is independently reviewable>
- Source: <source commit(s), files, and/or hunks>
- Commit message:
  ```text
  <full Conventional Commit message>
  ```
- Files: `<path>` — <complete logical change>
- Hunks / notes: <exact hunk selection or transformation if shared>
- Excluded: <related changes assigned to another layer, if any>
- Validation: `<commands>`

## Approval required
Reply with explicit approval (e.g., `approve this exact stack`) or request changes. Nothing has been modified.
```

### Phase 2: Construct and Verify Local Stack

1. After approval, re-check current branch, source tip, base tip, worktree cleanliness, and branch-name availability. If any input changed, stop and regenerate the proposal.
2. Build branches in order from local base using the simplest safe method:
   - Compliant coherent commits: create branch and cherry-pick (keeping authorship when appropriate).
   - Coherent commit needing a message rewrite: apply patch without committing and commit with the approved Conventional Commit message (keeping authorship when appropriate).
   - Split commit: apply only approved files/hunks, inspect the staged diff, and commit—never use `git commit -a` or broad staging on hunk selections.
   - Reorder or reshape the proposal rather than creating a broken intermediate branch. Remove only temporary refs created by this skill.
3. **Conflicts**: Never auto-resolve. Stop, report the conflicting branch, commit, and files, and ask whether to revise the proposal. Abort only this skill's in-progress operation unless the user needs recovery state kept.
4. **Per-branch check** (after each branch, before continuing):
   - Show `git status --short` and the staged/committed diff (authoritative—stop and re-approve if anything is outside approved scope).
   - Verify tip and direct parent commits.
   - Verify commit title and message match the approved Conventional Commit exactly (barring disclosed mechanical trailers).
   - Run approved focused validation when practical, then run the layer review checkpoint.
5. **Register stack**: Run `gh stack init --base <base> <branch-01> <branch-02> ...` and verify with `gh stack view --short`.
6. **Final offline 7-point check**: (1) source branch still at original tip; (2) each stack branch exists and builds on the previous one; (3) each branch diff vs. its direct parent contains only its approved layer; (4) combined diff from base matches the source's intended diff; (5) worktree clean unless requested otherwise; (6) `gh stack view --short` shows the approved bottom-to-top order; (7) no remote-tracking ref or remote config changed.

### Collision & Recovery Rules

- Existing local stack on source: inspect and ask whether to extend, replace, or leave untouched; never overwrite.
- Target branch already exists: stop and ask for alternate names.
- Partial failure: report exactly what was created and what remains; never retry destructively or delete branches without explicit approval, except under the global disposable-branch rule.

## Review Checkpoints & Handoff

- Use the `@reviewer` subagent for read-only reviews at **planning**, **after each PR layer**, and on the **complete stack** before handoff or publication. Pass the plan at planning; previous layer tip (`Base`) and current tip (`Head`) for layer reviews; local base/top tips and per-layer results for the final review.
- Review the exact supplied range, connected code, and context for concrete bugs, security/data-loss risks, edge cases, compatibility, and test gaps (at planning, check against the repo without treating an empty diff as implementation evidence). Distinguish concrete deployment-breaking bug fixes from defensive contract tightening; keep the latter out of CI/test improvements unless agreed. Record resolved target, range, and checks run. Verdicts: `request changes` (supported blockers), `needs investigation` (unresolved uncertainty), `approve` (no blocker remains).
- Fix supported blockers and clear in-scope issues; treat non-blocking suggestions as optional unless asked. Run one focused follow-up with the prior report and dispositions; if blockers remain, the verdict is `needs investigation`, or scope must change, stop and ask the user. If a target cannot be resolved locally, ask—never guess.
- Draft each PR with `write-pr` from its actual diff, checks, and stack position (keeping the approved PR title). Before handoff, run the final stack review and report branches, commit IDs, purposes, drafts, validation/checks, review results, and local-base limitations. Once the work is committed and verified, remove clean session-owned worktrees and restore any detached main checkout; leave pre-existing and dirty worktrees alone.
- Unless requested, leave publishing to the user: `gh stack submit` pushes branches and creates/updates stacked PRs; advise checking flags for draft PRs. If not using `gh stack`, note each PR bases on the branch immediately below it with the first on `main`. For an explicitly requested push or separately approved publication, finish final review first, resolve blockers unless the user explicitly accepts them, and recheck branch tips against the reviewed stack immediately before writing.
