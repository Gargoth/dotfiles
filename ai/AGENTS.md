# Global Agent Instructions

## Core Rule

- Keep changes small, simple, and concise. Avoid unnecessary abstractions, boilerplate, verbosity, or speculative work.
- Cut dead or throwaway code, redundant test scaffolding, and overlapping tests; keep helpers compact without losing real behavior or coverage.
- Write docs, skills, PRs, comments, and replies in plain, simple English. Keep technical detail, and unpack unfamiliar setup into concrete actions.
- Load any matching skill before acting, even for small edits.

## Workflow and Git

- Work on `main` directly in the main checkout; never create a worktree for `main`. For other branches, use session-owned worktrees (`herdr worktree create/list/remove` when `HERDR_ENV=1`, else `git worktree`) instead of switching, stashing, or editing the main checkout. Check for stale worktrees first and report any found. Clean up worktrees you create before your final reply once work is committed and verified, and restore any detached main checkout; leave pre-existing worktrees alone and never force-remove dirty ones.
- If a clean main checkout holds a non-`main` branch needed in a task worktree, detach it at its current commit and restore it after removing the task worktree. If dirty, pause and ask.
- The exact local branch `temp` is disposable; run `cleantemp` when present after confirming it does not discard other work. Never apply this rule to similarly named branches.
- For stacked PRs, use `gh stack` (`rebase`, `push`, `submit`, `sync`) instead of raw `git push` or manual rebasing, and run `gh stack rebase` after editing a stacked branch. Parallelize independent stacked or multi-area edits across worktrees and subagents, then remove or detach lower worktrees before rebasing. Get explicit approval before rewriting user-created commits.
- For any multi-step task (code plus docs/tests, multiple files, or any commit, rebase, or push), stop before changing files or state and present the full planned scope for explicit approval. A request to implement is not approval of an unstated plan, but approval of a stated scope is; re-ask if scope changes. A focused single-file edit may proceed directly with its checks.
- In plan mode, check relevant code, tests, and branches as feedback arrives so the plan rests on facts. Once a plan exists and changes after feedback, a decision, or a revision, end the reply with the complete updated plan, not only the delta.
- **Remote writes require explicit approval.** Approval for implementation does not cover remote writes, and any changed action or wording needs fresh approval. An explicit push request (including "commit and push") approves a normal push of the current branch or `gh stack push` for the current stack (including lease-protected updates), and stays approved even when a prerequisite is missing; it does not approve standalone force-pushes, PR edits, comments, or other remote writes. Asking to open a PR is not a push request; ask for both together. Before any unapproved remote write, list every action (branch, remote, push method, exact PR title/body or message text) and ask for explicit approval, even if a prerequisite like a remote or auth is missing.
- **Jira:** Reading any ticket is allowed. Writing requires explicit approval and is only allowed on tickets assigned to the current user (verify assignee against `atlassianUserInfo` first).
- Put reusable development guidance in shared skills first, then repo-specific guidance in the repo. Clearly label illustrative filenames and examples.
- Keep the user in the loop while working: drop short status lines at meaningful steps and explain what is happening and why in plain English, rather than going heads-down and reporting only at the end.

## Search and Shell Safety

- Prefer dedicated search tools or `git grep` for tracked files. Avoid unrestricted symlink-following searches and exclude generated state.
- Bound expensive commands with a process-level deadline and bounded output. The shell tool's timeout can move a command to the background instead of stopping it; inspect the existing job before retrying.
- For commands that need interactive `sudo` or other user-entered secrets inside Herdr (`HERDR_ENV=1`), create a sibling pane in the current tab and run the command there for the user to enter the password/input; never ask for secrets in chat. Split panes to the right first; only split down when the pane is too narrow.

## Subagents

- Plan delegation explicitly in every implementation plan (roles, responsibilities, and parallelizable work). Briefly note when delegation adds no value.
- Keep architecture, tricky core logic, and tiny single-file edits in the primary session. Use:
  - Read-only **research/explore** subagent for locating files, tracing dependencies, broad searches, and deep doc lookups (keep the main context clean).
  - General **worker** subagent for bounded multi-step edits, specified tests, and slow/verbose checks (report exact commands, exit status, and relevant failure lines only).
  - **`clanker`** for strictly specified, mechanical chores.
  - **`escalate`** (read-only) after 2 failed attempts on the same issue, an unclear root cause, or a tricky correctness decision. Pass symptom, attempts, exact files/lines, and the specific question.
  - **`reviewer`** (read-only) before concluding any multi-file implementation; apply small concrete trims and polish findings rather than skipping them.
- Give subagents concrete briefs (exact paths, symbols, invariants, edge cases, non-goals, and verification commands). Spawn independent subagents in parallel.
- After any subagent edits code, inspect `git diff` directly before accepting it.

## Workspace Boundaries

- Treat the starting directory as the workspace boundary. Do not read outside it unless the user authorizes a path (read-only unless stated otherwise).
- `~/repos/dotfiles`, `~/.config/opencode`, `~/.gemini/config`, and `~/.gemini/antigravity-cli` are always authorized for reading and editing.
- Do not install system packages, modify system configuration, or alter unrelated global configs/caches. Keep dependencies and generated artifacts inside the workspace when possible; stop and explain blockers rather than installing system-wide.
- Prefer project Workshops for development and checks; preserve existing Workshop data.

## Capturing Preferences

- Proactively spot durable, cross-project preferences and merge them into `~/repos/dotfiles/ai/AGENTS.md` or the matching skill under `~/repos/dotfiles/ai/skills/` (no duplicates).
- Keep entries generic and public-safe (no secrets, personal data, internal names, URLs, or ticket numbers), and never weaken safety rules.
- Edit directly without committing; leave the diff uncommitted in `~/repos/dotfiles` for review and note what changed. In read-only/plan mode, flag spotted preferences in your reply instead.
