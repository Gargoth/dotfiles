---
name: split-branch-stack
description: Split an existing Git branch into a reviewed local stack of focused branches and commits based on main. Use when the user asks to split, stack, layer, or turn a branch into multiple pull-request-sized branches.
compatibility: Requires Git and the GitHub CLI with the gh-stack extension. GitHub publishing is intentionally manual and is never performed by this skill.
---

# Split Branch Stack

Create a local, reviewable `gh` stack from an existing source branch. The stack
is intended to become a sequence of GitHub stacked pull requests later:

```text
main <- stack/01-foundation <- stack/02-behavior <- stack/03-integration
```

The source branch is preserved. This skill initializes local `gh` stack
metadata after the branches are created, but never pushes, fetches, creates a
remote pull request, or changes remote stack state.

## Hard Safety Rules

- Treat the operation as two separate phases: proposal and execution.
- Do not create, delete, reset, rebase, cherry-pick, stage, or commit anything
  during the proposal phase.
- Do not execute any mutating Git command until the user explicitly approves
  the complete proposal. Approval must cover branch names, commit titles, and
  the complete logical scope of every proposed commit. Do not require the user
  to review full patches unless they request them.
- Use Conventional Commit messages for every proposed and created commit. Each
  title must use `<type>(<optional-scope>): <description>` and an appropriate
  type such as `feat`, `fix`, `refactor`, `test`, `docs`, `build`, `ci`, or
  `chore`. Use `!` or a `BREAKING CHANGE:` footer when the change is breaking.
  Reject or revise source commit messages that do not comply rather than
  carrying them into the new stack unchanged.
- If the user changes a title, branch name, grouping, or patch after approval,
  stop and present the affected proposal again for approval.
- Never run `git push`, `git fetch`, `git pull`, or any command that contacts a
  remote. Do not assume that local `main` is current with `origin/main`.
- Never run `gh stack submit`, `gh stack link`, `gh stack sync`, `gh stack push`,
  `gh pr create`, or an equivalent publishing command. `gh stack init` is the
  sole allowed `gh stack` mutation and is used only to register the completed
  local branches.
- Do not install `gh` extensions or other tools automatically.
- Do not delete or overwrite an existing branch. Choose new names or ask the
  user to resolve a collision.
- Do not discard uncommitted user work. If the source worktree or repository
  has relevant uncommitted changes, stop and ask how to handle them.
- Do not rewrite the source branch. If its commits must be transformed, make
  the transformations on newly created branches or temporary local refs.
- Never expose credentials, tokens, or remote URLs unnecessarily in output.

## Invocation

The user should identify the source branch, for example:

```text
Split feat/large-change into a local stack based on main.
```

Ask for any missing information before inspecting deeply:

- source branch, if it is not clear from the request;
- base branch, defaulting to `main` only when `main` exists locally;
- optional branch-name prefix or naming convention;
- whether the resulting branches should be created in the current worktree or
  whether the user wants guidance for separate worktrees.

The default is to use the local `main` ref exactly as it exists. If local
`main` is missing, do not fetch it; explain that the user must make it
available locally and then retry.

## Phase 1: Read-Only Proposal

Perform only read-only inspection until approval. Commands such as `git status`,
`git branch`, `git log`, `git show`, `git diff`, `git merge-base`, and
`git diff-tree` are allowed. Do not use commands that update reflogs, refs,
the index, the working tree, or remote state.

1. Verify that `gh stack` is installed and supports `gh stack init`; if it is
   unavailable, stop before proposing changes and explain the requirement.
2. Read repository instructions that apply to Git changes, commits, tests, and
   pull requests, including `AGENTS.md` files and relevant contribution docs.
3. Verify the source and base branches exist locally. Record the source tip,
   base tip, merge base, and whether the source is a descendant of the base.
4. Check the worktree and index. Require a clean state unless the user has
   explicitly described the uncommitted changes as part of the requested
   source material. Never silently include them.
5. Inspect the source-only history and diff relative to the base. Read every
   candidate commit title, body, and patch. Look for dependencies, generated
   files, migrations, API boundaries, tests, and commits that combine multiple
   concerns. Check each source commit message for Conventional Commit
   compliance and propose a compliant replacement when needed.
6. Propose the smallest useful number of independently reviewable layers. Do
   not split a cohesive change merely to make more branches. Keep tests and
   documentation with the behavior they validate or explain.
7. Prefer preserving existing coherent commits. For mixed commits, propose
   exact file or hunk selections and explain how the resulting commit will be
   constructed. Do not claim a mixed commit can be cherry-picked unchanged.
8. Choose unique branch names that clearly encode order. A typical convention
   is `<prefix>/01-<slug>`, `<prefix>/02-<slug>`, and so on. Confirm every name
   against local refs before execution.

Present a concise complete proposal in this form:

```markdown
## Proposed local stack

Base: `main` at `<short-sha>`
Source: `<source>` at `<short-sha>`

`main`
  -> `<branch-01>`
  -> `<branch-02>`

### 1. `<branch-01>`
Commit title: `<exact title>`
Purpose: <why this is an independent reviewable layer>
Source material: <source commit(s), files, and/or hunks>
Validation: `<commands>`

#### Proposed commit scope

```text
<full commit message, including body if proposed>
```

The commit title and any body or footer must be a valid Conventional Commit
message. Keep the title concise, use the narrowest meaningful scope when one is
useful, and preserve a `BREAKING CHANGE:` footer when applicable.

Files:
- `<path>` — <complete logical change in this layer>

Hunks or construction notes:
- <exact hunk-level selection or transformation required when a file is shared>

Excluded from this layer:
- <related changes intentionally assigned to another layer, if any>

### 2. `<branch-02>`
...

## Approval required

Review the branch names, commit messages, purposes, file/hunk scopes, exclusions,
and validation commands. Reply with an explicit approval such as `approve this
exact stack`, or request changes. Nothing has been modified.
```

Do not include complete diffs by default. If the user asks for complete patches,
show them in consecutive chat sections or, if the user agrees, write a read-only
proposal artifact inside a clearly named temporary directory. Never abbreviate a
patch while claiming it is complete.

Do not proceed on ambiguous responses such as “looks good” when the proposal is
not clearly identified. Ask for explicit approval. If the user approves only
some layers, revise the proposal and show the complete affected scopes again.

## Phase 2: Create the Local Stack

After explicit approval, re-check the current branch, source tip, base tip,
worktree cleanliness, and branch-name availability. If any input changed,
stop and regenerate the proposal. Do not silently apply an old approval.

Create the stack from the local base, in order, using the approved titles and
approved contents. Use the least surprising mechanism for each layer:

 - For unchanged coherent commits whose messages already comply, create the
   next branch and cherry-pick the approved commit(s), preserving authorship
   when appropriate.
 - For a split commit, create the next branch from its parent, apply only the
   approved files or hunks, inspect the staged diff, and create the approved
   commit. Repeat for the remaining hunks on the appropriate layer.
 - If an unchanged coherent commit needs a message change, apply its patch
   without committing and create the approved Conventional Commit message,
   preserving authorship when appropriate.
 - If a commit depends on a later or unrelated commit, reorder or reshape the
   proposal instead of forcing a broken intermediate branch.
 - Use `git commit` only after verifying the staged patch matches the approved
   logical scope exactly. Use the approved Conventional Commit title and
   message exactly, unless Git requires a mechanical trailer that was
   disclosed beforehand.
 - Never use `git commit -a` or broad staging when the proposal selected hunks.
 - Do not create temporary branches that remain behind as user-visible debris;
   if temporary refs are necessary, name them clearly and remove only refs the
   skill created after successful completion.

If a cherry-pick or patch application conflicts, stop. Do not resolve the
conflict automatically because that changes the reviewed contents. Report the
conflicting branch, commit, and files, and ask whether to revise the proposal.
Leave recovery state intact only when the user needs to resolve it; otherwise
abort only the operation started by this skill, never unrelated user work.

After each branch is created:

1. Show `git status --short` and the staged or committed diff.
2. Verify the branch tip and its parent are the expected commits.
3. Verify the commit title and message match the approved Conventional Commit
   message exactly.
4. Run the approved focused validation when practical.
5. Continue only if the result matches the approved proposal.

The execution diff is the authoritative patch review. If it contains any file
or hunk outside the approved scope, stop and request approval for the changed
scope before continuing.

After all approved branches have been created and individually validated,
initialize the local `gh` stack in bottom-to-top order:

```shell
gh stack init --base <base> <branch-01> <branch-02> ...
```

Run this only after the branch and commit checks above pass. Do not use
`gh stack link`, `gh stack submit`, `gh stack push`, or any other command that
publishes or synchronizes with GitHub. Verify the result with:

```shell
gh stack view --short
```

At the end, verify all of the following without contacting a remote:

- the source branch still points to its original tip;
- each stack branch exists and is ordered on top of the previous branch;
- each branch's diff against its direct parent contains only its approved layer;
- the cumulative diff from `main` matches the source branch's intended diff;
- the worktree is clean, unless the user explicitly requested otherwise;
- `gh stack view --short` shows the approved branches in bottom-to-top order;
- no remote-tracking ref or remote configuration was modified.

Report the final local stack with branch names, commit IDs, titles, validation
results, and any limitations caused by using local `main`.

## GitHub Handoff

The local `gh` stack is already initialized. End with a manual publishing
nudge, not an action. Explain that the user must review and publish the local
branches themselves with `gh stack submit` when ready. Warn that this pushes
branches and creates or updates stacked pull requests.

```shell
gh stack submit
```

This command is informational only. Never run it. If the user wants draft PRs,
tell them to confirm the extension's current flags and publishing behavior
before running it. If they do not use `gh stack`, explain that each PR must use
the branch immediately below it as its base, with the first PR based on `main`.

## Recovery and Existing Work

- If the source branch already has an associated local stack, inspect it and
  ask whether to extend, replace, or leave it untouched. Do not overwrite its
  branches or stack metadata.
- If any intended branch already exists, stop and request alternate names.
- If execution stops after creating some branches, report exactly what was
  created and what remains. Do not retry destructively or delete branches
  without explicit user approval.
- If the user asks to publish, remind them that publishing is outside this
  skill's permissions and provide the `gh stack submit` handoff only.
