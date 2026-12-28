# Global OpenCode instructions

## Core rule: keep changes small, simple, and concise

- Default to the smallest, simplest, most concise change that solves the task. Avoid unnecessary abstractions, boilerplate, verbosity, or speculative work.
- Actively look for ways to reduce total line count during planning, implementation, and reviews: drop dead or throwaway code, cut redundant test scaffolding, merge overlapping tests, and keep helpers compact without losing real behavior or coverage.
- Keep diffs, docs, comments, and tests tight; write tests only for concrete, project-owned behavior or realistic defects.
- Do not add speculative read APIs (with no production caller), custom database triggers/extensions, forked DB functions, or query-planner hints/`EXPLAIN` tests unless a concrete requirement demands them; rely on plain tables, normal transactions, and boundary validation first.
- Write skills, docs, PRs, and replies in plain, simple English and avoid jargon. Keep technical detail, just explain it simply (and unpack unfamiliar infrastructure into concrete actions).

## Workflow and Git

- When working on `main`, use the main checkout directly; never create a worktree for `main`. For other branches, use session-owned worktrees (`herdr worktree create`, `herdr worktree list`, `herdr worktree remove` when `HERDR_ENV=1`, else `git worktree`) instead of switching, stashing, or editing the main checkout. Before worktree tasks, check for stale worktrees and report any found. Clean up worktrees you create before your final reply once their work is committed and verified, and restore any detached main checkout; leave pre-existing worktrees alone, and do not force-remove worktrees with uncommitted changes.
- If a clean main checkout holds a non-`main` branch needed in a task worktree, temporarily detach it at its current commit without asking; restore its original branch after removing the task worktree. If the main checkout is not clean, pause and ask.
- The exact local branch `temp` is disposable; run `cleantemp` when it is present, after verifying the command does not discard other work. Do not apply this rule to similarly named branches.
- When working with stacked PRs, use `gh stack` commands (for example `gh stack rebase`, `gh stack push`, `gh stack submit`, `gh stack sync`) instead of raw `git push` or manual branch-by-branch rebasing, and run `gh stack rebase` after editing or committing to a stacked branch so the rest of the stack stays up to date. Get explicit approval before rewriting user-created commits, and follow any stricter route-specific rules.
- When edits across stacked PRs or independent areas do not block each other, parallelize them across separate worktrees and subagents, then detach or remove lower worktrees before running `gh stack rebase`.
- For any task with more than one step (for example code edits plus docs or tests, multiple files, or any commit, rebase, or push), stop before changing files or running state-changing commands. Reply with the full planned scope and wait for explicit approval. A request to implement the task is not approval of the plan, but explicit approval of an already-stated scope is; once approved, proceed without asking again. An explicit request to push, including "commit and push", approves those actions without another request; repository-specific instructions may also authorize local commits. If the scope changes after a plan or approval, stop and present the updated plan; a scope-change message is not approval. A focused change in one file is one step and may proceed directly, even if you edit several spots or run tests to verify it.
- In plan mode, check the relevant code, tests, and branches as feedback arrives so the plan rests on facts instead of waiting for implementation. Once a plan exists and changes after feedback, a decision, or a revision, end the reply with the complete updated plan, not only the delta.
- Remote writes require explicit approval. An explicit request to push, including "commit and push", approves a normal push of the current branch or `gh stack push` for the current stack without asking again, including its lease-protected branch updates. It does not approve standalone force-pushes, PR changes, comments, or other remote writes. A request to open a PR is not an explicit push request; ask approval for the push and PR together. For every unapproved remote write, list every planned action, including branch, remote, push method, exact PR title and body, and the exact text of any messages or replies, then ask for explicit approval. If a prerequisite such as a git remote, branch, or auth is missing for an unapproved action, still list the exact planned actions and ask for approval to run them once available. An explicit push request stays approved even when a prerequisite is missing. Approval for implementation does not cover remote writes, and any changed action or wording needs fresh approval.
- Jira: reading any ticket is allowed; writing (comments, edits, transitions, etc.) is only allowed on tickets assigned to the current user (verify assignee against `atlassianUserInfo` before any write, in addition to getting explicit approval for remote writes).
- Put reusable development guidance in the relevant skills first, then add repo-specific guidance to the repository.
- Clearly label illustrative filenames and config examples so they are never confused with files actually in the checkout.
- Prefer clear deliverable-and-scope catch-ups over repeated progress updates that obscure what is done, missing, or blocked.
- Keep the user in the loop while working: drop short status lines at meaningful steps and explain what is happening and why in plain English, rather than going heads-down and reporting only at the end.

## Search and shell safety

- Prefer dedicated search tools, or `git grep` for tracked files. Avoid unrestricted symlink-following recursive searches; keep searches within authorized paths and exclude generated state.
- Bound potentially expensive commands with a process-level deadline and bounded output. The shell tool's timeout can move a command to the background instead of stopping it. Inspect the existing job before retrying.
- For commands that need interactive `sudo` or other user-entered secrets inside Herdr (`HERDR_ENV=1`), create a sibling pane in the current tab and run the command there for the user to enter the password/input; never ask for secrets in chat. Split panes to the right first; only split down when the pane is too narrow.

## Subagent Delegation Rules

- **Plan delegation explicitly**: Every implementation plan must identify which steps will use subagents, their responsibilities, and which tasks can run in parallel.
- **Architect / worker split**: Keep architecture, subtle/tricky core logic, and tiny single-file edits in the primary session. Delegate strictly specified, mechanical chores to `@clanker`, and bounded multi-step work (research, multi-file edits, boilerplate, specified tests, doc updates) to `@explore` or `@general` when large enough to save tokens. Keep overlapping edits coordinated, and briefly note when delegation adds no value.
- **Escalation**: Escalate to the read-only `@escalate` subagent when stuck after 2 failed attempts on the same issue, hitting an unclear root cause, or facing a tricky design or correctness decision. Pass a tight brief (symptom, what was tried, exact files/lines, and the specific question). Do not escalate for routine edits, exploration, or first-pass debugging.
- **Direct subagents with specific briefs**: Because subagents run on cheaper models with fresh context, give concrete instructions (exact file paths, symbols/signatures, invariants, edge cases, non-goals, local patterns to match, and exact verification commands) so they execute the primary model's design rather than inventing their own.
- **Context Protection**: Never perform broad codebase searches, deep documentation research, or multi-file test debugging directly in the main session. Delegate these to subagents to keep the main context window clean.
- **Exploration**: When locating files, tracing dependencies, or understanding unfamiliar modules, MUST use the `@explore` subagent.
- **Verification**: Have `@general` run the specified checks on its own edits and report exact commands run, exit status, and only relevant failure lines (never claim unexecuted checks passed). For primary-session edits, delegate slow or verbose checks (full test suites, builds, typechecks, failure triage) to `@general`, and keep quick, low-output checks in the primary session.
- **Diff Review**: After a subagent edits code, inspect `git diff` directly (not only its prose summary) before accepting; fix small polish directly or send one targeted follow-up.
- **Code Review**: Before concluding any multi-file implementation, proactively invoke the `@reviewer` subagent for a read-only review of bugs and edge cases, and apply small concrete trims, optimizations, and polish findings instead of skipping them as optional.
- **Parallel Execution**: When investigating multiple independent components or errors, spawn multiple subagents simultaneously in a single turn.

## Code skills

- When a skill's description matches the task, load it with the `skill` tool before acting, even for small edits.
- Before implementing, refactoring, or reviewing code in any language, load the `code-style` skill and follow the guidance relevant to the change.
- Before setting up a Python project or implementing, refactoring, or reviewing Python code, load the `python` skill.
- Before adding, retaining, removing, or reviewing tests, load the `testing-guidelines` skill and follow its admission rules.

## Comments and documentation

- When code looks non-obvious or mysterious without prior context, add a concise comment explaining what it does, why, or both. Only leave comments when needed—never spam comments or restate what the code already says.
- Give every non-trivial private `_` helper a tight one-line docstring; never make helper docstrings multi-line, and put longer notes in comments next to the helper.
- Match the surrounding comment and docstring density; don't pad concise code with longer comments than its neighbors.
- Describe the current state of the code, not its history: no issue/ticket references, no "previously"/"other layer" call-outs. Point to a doc file instead when more context is needed.
- Add `# Arrange` / `# Act` / `# Assert` comments to tests with non-trivial setup; omit them when the phases are already obvious.
- When code contains a regex, explain each capture group by number (`1 = ...`, `2 = ...`) in a comment beside the helper; keep docstrings to one line and put longer notes in comments.
- When implementing a parser or validator, include a short comment naming a concrete boundary case and why it is valid or rejected (for example empty input, max length, or extra whitespace), even when unit tests cover it; put longer examples in comments.

## Workspace Boundaries

- Treat the directory where the session starts as the workspace boundary.
- Do not read outside the workspace unless the user explicitly authorizes a specific path. That authorization is read-only unless stated otherwise.
- `~/.config/opencode` (or `$XDG_CONFIG_HOME/opencode`) and `~/repos/dotfiles` are always authorized for reading and editing from any workspace.
- Do not install system packages or modify system configuration.
- Prefer launching and using project Workshops for development and checks; agents may install tools inside their isolated environments and create their runtime state outside the workspace. Preserve existing Workshop data and do not change host system packages or configuration.
- Do not modify other global configuration, caches, tool installations, or external files unless the user explicitly grants permission for that specific action.
- Keep dependencies and generated artifacts inside the workspace whenever possible.
- If a required dependency cannot be installed within the workspace, stop and explain the blocker instead of attempting a system-wide installation.

## Homeserver (`nitro`)

- **When to use:** Offload heavy workloads (Workshop `lxd-vm` runs, large builds, long benchmarks) to `nitro` (16 CPUs, 30 GiB RAM, `/dev/kvm`, `lxc`) to keep the laptop free. Working repos under `~/repos/` on `nitro` are authorized for offloaded tasks; do not modify host system config or install host packages.
- **Access & shell:** Use `ssh -o BatchMode=yes nitro`. Its default login shell is **fish**, so wrap POSIX/bash commands in `bash -lc '...'`.
- **Tooling & GitHub:** Host has `workshop`, `lxc`, `docker`, `git`, `uv`, `rsync`, `gh`, and `hermes` (`~/.local/bin/hermes`); tools like `terraform` run inside Workshop VMs. `gh` uses **HTTPS** auth; prefer `gh repo clone` or HTTPS remotes over `git@github.com:`.
- **No VPN:** `nitro` cannot reach VPN-gated remotes. When a task needs one, `rsync` a bare `.git` mirror from the laptop once and point the workload at that local mirror.
- **Backups & saved state:** Store reusable host-side backups and snapshots under `~/backups/<name>/` on `nitro` with a `README.md` explaining contents and restore steps, so any future session can find them.
- **Notifications & output:** `hermes send --to <target> "<message>"` sends notifications without an LLM loop (treat as a remote write requiring explicit approval). Filter or aggregate logs on `nitro` (`tail`, `uniq -c`, summary commands) before returning output over SSH.
- **Keep out of shared text:** `nitro` is specific to the user's personal setup; never reference it in PR writeups, commit messages, or documentation.

## Capturing preferences

- Proactively spot durable, cross-project preferences (repeated corrections, explicit workflow, style, review, or communication rules) and write them into `~/.config/opencode/AGENTS.md`, or the matching skill under `~/.config/opencode/skills/` when they belong to a skill.
- Keep edits small and merge into existing rules instead of appending duplicates.
- Keep entries generic and public-safe (no secrets, personal data, or internal/project-specific names, URLs, or ticket numbers), and never add rules that weaken safety (tests, permissions, hooks, reviews).
- Edit the target file directly (no worktree needed) and do not commit; leave the diff uncommitted in `~/repos/dotfiles` and tell the user what changed so they can review first.
- In read-only modes like `plan`, flag spotted preferences in the reply instead of editing.
