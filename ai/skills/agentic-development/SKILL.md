---
name: agentic-development
description: Take new goals through clarification, local PR-layer planning, implementation, review checkpoints, and PR drafts, or split an existing branch into a reviewed local gh stack of focused branches and commits based on main. Use for broad, ambiguous, or multi-step feature requests that need planning and PR handoff, even when the workspace is not yet a Git repository.
compatibility: Requires Git and gh stack. Does not publish by default.
---

# Agentic Development

Deliver a locally reviewed `gh` PR stack and evidence-based PR drafts—either from a new goal (Route A) or by splitting an existing source branch (Route B).

## Shared Rules

- **Required skills**: Load `code-style`, `python` (for Python), and `testing-guidelines` for code work; `write-pr` for PR drafts; `git-commit` for staged handoffs when local commits are not delegated.
- **Local base**: Default to local `main` as-is unless the user names another base. Never fetch or pull to update it, and do not assume it matches `origin/main`. If local `main` is missing, stop and ask.
- **Preserve existing work**: Never discard uncommitted user work, overwrite existing branches, install `gh` extensions or tools automatically, or expose credentials/tokens/remote URLs unnecessarily. Follow the global worktree and disposable-`temp` rules.
- **Conventional Commits**: Format every commit as `<type>(<optional-scope>): <description>` (with `!` or `BREAKING CHANGE:` when breaking). Rewrite non-compliant source messages.
- **Approval and remote safety**: Never edit code or Git state before explicit approval covering branch names, PR/commit titles, full scope, exclusions, validation, and (on Route A) whether local commits are delegated. Re-ask if scope, titles, or grouping change. Do not proceed on vague replies like "looks good". Follow the global remote-write rules; push only after final review, and drafting PRs never authorizes remote writes (`gh stack submit`/`link`/`sync` require explicit approval).

## Route A: New Work (Goal -> PR Stack)

1. Read repo instructions, relevant code, callers, tests, config, local base, and worktree state. If starting on a branch with existing commits, confirm it is the intended base and preserve them.
2. Write down the goal, acceptance criteria, constraints, behavior, and risks. If the approach is unclear, propose the smallest workable direction with tradeoffs and ask focused questions before starting.
3. Plan the PR structure:
   - Prefer smaller, focused PRs over fewer large ones; make independent changes standalone instead of forcing them into a stack (without splitting inseparable changes).
   - For each layer specify purpose, PR title, branch/base, exact scope and dependencies, hunk ownership for shared files, exclusions, and validation. Assign each change to exactly one PR.
   - Distinguish fixes inherited through rebasing from separate changes needed on specific branches.
   - Pull test-runner prerequisites forward with the first affected tests so intermediate layers do not break testing.
4. Run the planning review checkpoint, address supported findings, and get explicit plan approval before editing code or Git state.
5. Build independently testable non-`main` layers in parallel session-owned worktrees. Keep each layer within approved scope and passing repo checks. Commit only when delegated; otherwise stage and hand off with `git-commit`. Isolate blockers instead of dropping requested deliverables or blocking unrelated work.
6. Review each layer once ready, then assemble the stack in review order from the approved local base (`gh stack init`, or sequentially with `gh stack add`). Verify local parentage, per-layer scope, and combined coverage.
7. If a lower-layer fix leaves later layers out of date, review the fixed layer, run `gh stack rebase --no-trunk`, and re-review affected layers. Get explicit approval before rewriting user-created commits.

## Route B: Split Existing Branch (Local `gh` Stack)

Keep construction and verification offline. Leave the source branch untouched; never rewrite it or run `gh stack rebase`.

### Phase 1: Read-Only Proposal

Use read-only Git commands only (`status`, `branch`, `log`, `show`, `diff`, `merge-base`, `diff-tree`).

1. Ask for missing inputs: source branch, base (default local `main`), optional branch prefix, and current vs. separate worktree.
2. Verify `gh stack` is installed and supports `gh stack init`; stop and explain if unavailable.
3. Read repo instructions. Verify source and base exist locally; record tips, merge base, and ancestry. Require a clean worktree and index unless uncommitted changes were explicitly included.
4. Inspect all source-only commits (titles, bodies, patches) for dependencies, generated files, migrations, API boundaries, tests, mixed concerns, and Conventional Commit compliance.
5. Propose the fewest independently reviewable layers (keep tests and docs with their behavior) plus a PR title per layer. Keep coherent commits intact where possible; specify exact file/hunk selections for mixed commits. Pick unique ordered branch names (e.g., `<prefix>/01-<slug>`) verified against local refs.
6. Run the planning review checkpoint on the proposal, then present it using this template:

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
2. Build branches in order from local base:
   - Compliant coherent commits: create branch and cherry-pick.
   - Coherent commit needing a message rewrite: apply patch without committing and commit with the approved message.
   - Split commit: apply only approved files/hunks, inspect the staged diff, and commit (never `git commit -a`).
   - Reorder or reshape rather than creating a broken intermediate branch. Remove only temporary refs created by this skill.
3. **Conflicts**: Never auto-resolve. Stop, report the conflicting branch, commit, and files, and ask whether to revise the proposal. Abort only this skill's in-progress operation unless recovery state is needed.
4. **Per-branch check**: Inspect `git status --short` and the diff (stop if outside approved scope), verify tip/parent and commit message match approval, run focused validation, and run the layer review checkpoint.
5. **Register stack**: Run `gh stack init --base <base> <branch-01> <branch-02> ...` and verify with `gh stack view --short`.
6. **Final offline 7-point check**: (1) source branch at original tip; (2) each stack branch builds on the previous one; (3) each diff vs. direct parent contains only its approved layer; (4) combined diff from base matches source's intended diff; (5) worktree clean unless requested otherwise; (6) `gh stack view --short` shows approved order; (7) no remote-tracking ref or remote config changed.

### Collision & Recovery Rules

- Existing local stack on source: inspect and ask whether to extend, replace, or leave untouched; never overwrite.
- Target branch already exists: stop and ask for alternate names.
- Partial failure: report exactly what was created and what remains; never retry destructively or delete branches without explicit approval, except under the disposable-`temp` rule.

## Review Checkpoints & Handoff

- Run the read-only `reviewer` subagent at **planning**, **after each PR layer**, and on the **complete stack** before handoff or publication. Pass the plan at planning; `Base` and `Head` tips for layer reviews; local base/top tips and per-layer results for final review.
- Check concrete bugs, security/data-loss risks, edge cases, compatibility, and test gaps. Record resolved target, range, and checks run. Verdicts: `request changes`, `needs investigation`, `approve`.
- Fix supported blockers and clear in-scope issues; run one focused follow-up review. Stop and ask if blockers remain, uncertainty is unresolved, or scope must change.
- Draft each PR with `write-pr` from its actual diff, checks, and stack position. Report branches, commit IDs, purposes, drafts, validation/checks, review results, and local-base limitations. Once the work is committed and verified, remove clean session-owned worktrees and restore any detached main checkout; leave pre-existing and dirty worktrees alone. Leave publishing to the user (`gh stack submit`) unless explicitly requested/approved.
