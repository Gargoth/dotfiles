---
name: agentic-development
description: Take new goals through clarification, local PR-layer planning, implementation, review checkpoints, and PR drafts, or split an existing branch into a reviewed local gh stack of focused branches and commits based on main.
compatibility: Requires Git and gh stack. Does not publish by default.
---

# Agentic Development

Deliver a locally reviewed `gh` PR stack and evidence-based PR drafts—either from a new goal (Route A) or by splitting an existing source branch (Route B).

## Shared Rules

- **Required skills**: Load `code-style`, `python` (for Python), and `testing-guidelines` for code work; `write-pr` for PR titles/descriptions; `git-commit` for staged handoffs when local commits are not delegated.
- **Local base**: Default to local `main` as-is unless the user names another base. Never fetch or pull to update it, and do not assume local `main` matches `origin/main`. If local `main` is missing, stop and ask the user to make it available locally.
- **Preserve existing work**: Never discard uncommitted user work (stop and ask unless explicitly included), delete or overwrite existing branches, install `gh` extensions/tools automatically, or expose credentials, tokens, or remote URLs unnecessarily.
- **Conventional Commits**: Every proposed and created commit must use `<type>(<optional-scope>): <description>` (`feat`, `fix`, `refactor`, `test`, `docs`, `build`, `ci`, `chore`, with `!` or `BREAKING CHANGE:` when breaking). Revise non-compliant source messages instead of carrying them unchanged.
- **Explicit approval**: Never mutate code or Git state before explicit approval covering branch names, PR/commit titles, complete logical scope, exclusions, validation, and (on Route A) whether local commits are delegated. Do not proceed on ambiguous replies like "looks good" without an identified proposal. Re-approve any change to titles, branch names, scope, order, grouping, or patches.
- **Remote safety**: Keep work local by default. Remote writes (pushing, creating/editing PRs, `gh stack submit`/`link`/`sync`/`push`) always require explicit authorization listing intended actions, branches/push method, and exact text—drafting PRs never authorizes remote writes. On Route B, never contact a remote at all (`gh stack init` is the sole allowed `gh stack` mutation, and publishing is strictly manual).

## Route A: New Work (Goal -> PR Stack)

1. Read repository instructions, relevant code, callers, tests, config, local base, and worktree. If starting on a branch with existing commits, confirm it is the intended base and preserve its commits.
2. Record goal, acceptance criteria, constraints, behavior, and risks. If the approach is unclear, propose the smallest viable direction and tradeoffs and ask focused questions; do not start while a material decision is unresolved.
3. Propose the fewest useful PR layers (one PR is fine when cohesive). For each layer specify purpose, PR title, branch/base, exact scope and dependencies, hunk ownership for shared files, exclusions, and validation. Assign each change to exactly one PR.
4. Run the planning review checkpoint, address supported findings, and obtain explicit plan approval before editing code or Git state.
5. Implement one layer at a time within approved scope, meeting repo format/lint/type/test requirements. Commit only when delegated; otherwise use `git-commit` to stage/hand off and verify the user's commit matches before reviewing.
6. Create the first branch from the approved local base and review each layer before starting the next. After the first passes review, register it with `gh stack init`; after each subsequent layer passes review, create the next branch with `gh stack add`. Verify local parentage, per-layer scope, and cumulative coverage.
7. If a lower-layer fix leaves descendants stale, review the fixed layer, then—only with explicit authorization for the rewrite (and separate authorization for user-created commits)—run `gh stack rebase --no-trunk` and re-review affected layers.

## Route B: Split Existing Branch (Local `gh` Stack)

Preserve the source branch untouched; never rewrite it or run `gh stack rebase`.

### Phase 1: Read-Only Proposal

Use read-only Git commands only (`status`, `branch`, `log`, `show`, `diff`, `merge-base`, `diff-tree`). Do not update refs, reflogs, index, working tree, or remote state.

1. Ask for missing inputs: source branch, base (default local `main`), optional prefix/naming convention, and current vs. separate worktree.
2. Verify `gh stack` is installed and supports `gh stack init`; stop and explain if unavailable.
3. Read repo instructions. Verify source and base exist locally; record tips, merge base, and whether source descends from base. Require a clean worktree/index unless uncommitted changes were explicitly included.
4. Inspect all source-only commits (titles, bodies, patches) for dependencies, generated files, migrations, API boundaries, tests, mixed concerns, and Conventional Commit compliance.
5. Propose the fewest independently reviewable layers (keep tests and docs with their behavior) plus a PR title per layer. Prefer preserving coherent commits; specify exact file/hunk selections for mixed commits (never claim mixed commits can be cherry-picked unchanged). Choose unique ordered branch names (e.g., `<prefix>/01-<slug>`) verified against local refs.
6. Run the planning review checkpoint on the proposal, then present it in this form (omit full diffs unless requested; if requested, show complete patches in chat sections or an agreed temp-dir artifact without abbreviating):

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
2. Build branches in order from local base using the least surprising mechanism:
   - Compliant coherent commits: create branch and cherry-pick (preserving authorship when appropriate).
   - Coherent commit needing a message rewrite: apply patch without committing and commit with the approved Conventional Commit message (preserving authorship when appropriate).
   - Split commit: apply only approved files/hunks, inspect staged diff, and commit—never use `git commit -a` or broad staging on hunk selections.
   - Reorder/reshape the proposal rather than creating a broken intermediate branch. Remove only temporary refs created by this skill.
3. **Conflicts**: Never auto-resolve. Stop, report the conflicting branch, commit, and files, and ask whether to revise the proposal. Abort only this skill's in-progress operation unless the user needs recovery state intact.
4. **Per-branch check** (after each branch, before continuing):
   - Show `git status --short` and the staged/committed diff (authoritative—stop and re-approve if anything is outside approved scope).
   - Verify tip and direct parent commits.
   - Verify commit title/message match the approved Conventional Commit exactly (barring disclosed mechanical trailers).
   - Run approved focused validation when practical, then run the layer review checkpoint.
5. **Register stack**: Run `gh stack init --base <base> <branch-01> <branch-02> ...` and verify with `gh stack view --short`.
6. **Final offline 7-point check**: (1) source branch still at original tip; (2) each stack branch exists and is ordered on the previous; (3) each branch diff vs. direct parent contains only its approved layer; (4) cumulative diff from base matches source's intended diff; (5) worktree clean unless requested otherwise; (6) `gh stack view --short` shows approved bottom-to-top order; (7) no remote-tracking ref or remote config modified.

### Collision & Recovery Rules

- Existing local stack on source: inspect and ask whether to extend, replace, or leave untouched; never overwrite.
- Target branch already exists: stop and ask for alternate names.
- Partial execution failure: report exactly what was created and what remains; never retry destructively or delete branches without explicit approval.
- Publish request on Route B: remind the user publishing is outside this route's permissions and provide the manual handoff only.

## Review Checkpoints & Handoff

- Use the `@general` subagent for read-only reviews at **planning**, **after each PR layer**, and on the **complete stack** before handoff/publication. Pass the plan at planning; previous layer tip (`Base`) and current tip (`Head`) for layer reviews; local base/top tips and per-layer results for the final review.
- Review the exact supplied range, connected code, and context for concrete bugs, security/data-loss risks, edge cases, compatibility, and test gaps (at planning, check against the repo without treating an empty diff as implementation evidence). Record resolved target, range, and checks run. Verdicts: `request changes` (supported blockers), `needs investigation` (unresolved uncertainty), `approve` (no blocker remains).
- Fix supported blockers and clear in-scope issues; treat non-blocking suggestions as optional unless asked. Run one focused follow-up with prior report and dispositions; if blockers remain, verdict is `needs investigation`, or scope must change, stop and ask the user. If a target cannot be resolved locally, ask—never guess.
- Draft each PR with `write-pr` from its actual diff, checks, and stack position (keeping the approved PR title). Before handoff, run the final stack review and report branches, commit IDs, purposes, drafts, validation/checks, review results, and local-base limitations.
- End with a manual publishing handoff: `gh stack submit` (warn that it pushes branches and creates/updates stacked PRs; advise checking flags for draft PRs; if not using `gh stack`, note each PR bases on the branch immediately below it with the first on `main`). On Route A, if the user explicitly requests remote publication after final review (with no unresolved blockers or explicit acceptance), recheck branch tips against the reviewed stack immediately before writing.
