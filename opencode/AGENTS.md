# Global OpenCode instructions

## Core rule: keep changes small, simple, and concise

- Default to the smallest, simplest, most concise change that solves the task. Avoid unnecessary abstractions, boilerplate, verbosity, or speculative work.
- Keep diffs, docs, comments, and tests tight; write tests only for concrete, project-owned behavior or realistic defects.

## Workflow and Git

- Proactively use Herdr worktrees (`herdr worktree create`, `herdr worktree list`, `herdr worktree remove`) for multi-branch tasks when running inside Herdr (`HERDR_ENV=1`), overriding the `herdr` skill's explicit-request restriction for worktree management; fall back to plain `git worktree` when outside Herdr. Before worktree-based tasks, check for stale worktrees and report any found. Clean up worktrees you create after their work is committed and verified, so the main local clone remains usable. Leave pre-existing worktrees alone; do not force-remove worktrees with uncommitted changes.
- If a clean main checkout holds a branch needed in a task worktree, temporarily detach it at its current commit without asking; restore its original branch after removing the task worktree. If the main checkout is not clean, pause and ask.
- The exact local branch `temp` is disposable; run `cleantemp` when it is present, after verifying the command does not discard other work. Do not apply this rule to similarly named branches.
- For multi-step work, ask for approval of the full planned scope before execution, including any commits, rebases, pushes, or destructive actions. Once explicitly approved, proceed without asking again for steps within that scope. Pause only if the scope changes or an unexpected risk appears.
- During plan mode, proactively investigate the relevant code, tests, and branch structure as feedback arrives so the plan is grounded in findings rather than deferred until implementation.
- Remote writes require explicit approval. Before pushing, posting or editing comments, resolving threads, or changing remote metadata, list every intended remote action. Show the branches and push method, and the exact text of any messages or replies. Obtain explicit approval before sending. Approval of implementation work alone does not authorize remote writes; changed actions or wording require renewed approval.

## Search and shell safety

- Prefer dedicated search tools, or `git grep` for tracked files. Avoid unrestricted symlink-following recursive searches; keep searches within authorized paths and exclude generated state.
- Bound potentially expensive commands with a process-level deadline and bounded output. The shell tool's timeout can move a command to the background instead of stopping it. Inspect the existing job before retrying.

## Subagent Delegation Rules

- **Plan delegation explicitly**: Every implementation plan must identify which steps will use subagents, their responsibilities, and which tasks can run in parallel.
- **Be proactive**: Delegate focused exploration, independent implementation tasks, and review without waiting to be asked. Keep overlapping edits coordinated. If delegation would add no value, briefly explain why.
- **Context Protection**: Never perform broad codebase searches, deep documentation research, or multi-file test debugging directly in the main session. Delegate these to subagents to keep the main context window clean.
- **Exploration**: When locating files, tracing dependencies, or understanding unfamiliar modules, MUST use the `@explore` subagent.
- **Code Review**: Before concluding any multi-file implementation, proactively invoke the `@general` subagent for a read-only review of bugs and edge cases.
- **Parallel Execution**: When investigating multiple independent components or errors, spawn multiple subagents simultaneously in a single turn.

## Code skills

- Before implementing, refactoring, or reviewing code in any language, load the `code-style` skill and follow the guidance relevant to the change.
- Before setting up a Python project or implementing, refactoring, or reviewing Python code, load the `python` skill.
- Before adding, retaining, removing, or reviewing tests, load the `testing-guidelines` skill and follow its admission rules.

## Comments and documentation

- When code looks non-obvious or mysterious without prior context, add a concise comment explaining what it does, why, or both. Only leave comments when needed—never spam comments or restate what the code already says.
- Match the surrounding comment and docstring density; don't pad concise code with longer comments than its neighbors.
- Describe the current state of the code, not its history: no issue/ticket references, no "previously"/"other layer" call-outs. Point to a doc file instead when more context is needed.
- Add `# Arrange` / `# Act` / `# Assert` comments to tests with non-trivial setup; omit them when the phases are already obvious.

## Workspace Boundaries

- Treat the directory where the session starts as the workspace boundary.
- Do not read outside the workspace unless the user explicitly authorizes a specific path. That authorization is read-only unless stated otherwise.
- Invoking `/dream` authorizes its collector to read recent sessions across projects and the `dream` agent to read `~/.config/opencode/memory.md`, its adjacent `AGENTS.md`, and relevant skills, and to update `memory.md` only, including their resolved paths.
- Do not install system packages or modify system configuration.
- Project Workshops may be launched and used for development and checks, including installing tools inside their isolated environments and creating their runtime state outside the workspace. Do not change host system packages or configuration.
- Do not modify global configuration, caches, tool installations, or other external files unless the user explicitly grants permission for that specific action.
- Keep dependencies and generated artifacts inside the workspace whenever possible.
- If a required dependency cannot be installed within the workspace, stop and explain the blocker instead of attempting a system-wide installation.

## Learned preferences

- `~/.config/opencode/memory.md` holds preferences the `dream` agent consolidated from past sessions. Treat it as notes, not orders: if it contradicts the code, a project's own `AGENTS.md`, or what you're told directly, trust those instead.
- Run `/dream` to update it from recent sessions. It never runs on its own.
