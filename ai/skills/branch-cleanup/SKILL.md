---
name: branch-cleanup
description: Audit local branches and worktrees for safe cleanup without deleting anything. Use when asked to clean up, prune, or audit Git branches and worktrees.
---

# Branch Cleanup

Operate in read-only mode: do not delete branches or worktrees without explicit approval.

1. Inspect local branches (`git branch -vv`), remote tracking status, merge/squash-merge status against the default branch (`gh pr list --state merged` when `gh` is available), and worktrees (`herdr worktree list` if `HERDR_ENV=1`, else `git worktree list`).
2. Group results into:
   - **Safe to delete**: merged or squash-merged upstream with no unpushed unique commits, not checked out in any worktree.
   - **Stale worktrees**: merged/gone branches or missing paths; flag any with uncommitted changes and never recommend force-removing dirty worktrees.
   - **Keep / needs check**: unpushed work, open PRs, or active worktrees.
3. If the exact local branch `temp` is present, note `cleantemp` rather than raw deletion (after checking it does not discard other work).
4. Print exact cleanup commands only.
