# Global OpenCode instructions

- Use worktrees for multi-branch tasks, always under the project root's `.worktrees/` directory, including when creating them with Git directly. Before worktree-based tasks, check for stale worktrees and report any found. Clean up worktrees you create after their work is committed and verified, so the main local clone remains usable. Leave pre-existing worktrees alone; do not force-remove worktrees with uncommitted changes.
- If a clean main checkout holds a branch needed in a task worktree, temporarily detach it at its current commit without asking; restore its original branch after removing the task worktree. If the main checkout is not clean, pause and ask.
- The exact local branch `temp` is disposable; run `cleantemp` when it is present, after verifying the command does not discard other work. Do not apply this rule to similarly named branches.
- For multi-step work, ask for approval of the full planned scope before execution, including any commits, rebases, pushes, or destructive actions. Once explicitly approved, proceed without asking again for steps within that scope. Pause only if the scope changes or an unexpected risk appears.

## Subagent Delegation Rules

- **Context Protection**: Never perform broad codebase searches, deep documentation research, or multi-file test debugging directly in the main session. Delegate these to subagents to keep the main context window clean.
- **Exploration**: When locating files, tracing dependencies, or understanding unfamiliar modules, MUST use the `@explore` subagent.
- **Code Review**: Before concluding any multi-file implementation, proactively invoke the `@general` subagent for a read-only review of bugs and edge cases.
- **Parallel Execution**: When investigating multiple independent components or errors, spawn multiple subagents simultaneously in a single turn.

## Code skills

- Before implementing, refactoring, or reviewing code in any language, load the `code-style` skill and follow the guidance relevant to the change.
- Before setting up a Python project or implementing, refactoring, or reviewing Python code, load the `python` skill.

## Workspace Boundaries

- Treat the directory where the session starts as the workspace boundary.
- Do not read outside the workspace unless the user explicitly authorizes a specific path. That authorization is read-only unless stated otherwise.
- Do not install system packages or modify system configuration.
- Do not modify global configuration, caches, tool installations, or other external files unless the user explicitly grants permission for that specific action.
- Keep dependencies and generated artifacts inside the workspace whenever possible.
- If a required dependency cannot be installed within the workspace, stop and explain the blocker instead of attempting a system-wide installation.
