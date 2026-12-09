# Fish User Guide

This directory contains the Fish configuration and its autoloaded functions.
[Home Manager](../home.nix) defines the installed packages and links the
configuration. The [setup script](../ubuntu_setup.sh) targets Ubuntu 26.04 on
x86_64. Individual helpers have different prerequisites and platform limits; a
missing optional CLI does not mean the Fish configuration is broken.

## Configuration Layers

- `functions/` contains autoloaded public commands and internal helpers.
- `conf.d/` contains environment setup, interactive integrations,
  abbreviations, and prompt behavior.
- `completions/` contains small loaders that ask installed CLIs to generate
  their Fish completions.

Start a new Fish shell after activation.

## Prompt and text expansions

The configuration provides its own prompt and vi-mode text expansions. In insert
mode, `...` expands to `../..` (and further dots add `/..`), `!!` recalls the
last command, and `!$` recalls its last argument. In default key bindings these
expansions use the default mode instead. The prompt shows the current path,
Git status, virtual environment, command duration, and command failure status.
Git root detection is synchronous; Git status is refreshed asynchronously.

Existing `hydro_*` settings must be renamed to `dotfiles_prompt_*` (for example,
`hydro_ignored_git_paths` becomes `dotfiles_prompt_ignored_git_paths`). Remove
old universal variables with `set --erase --universal <old-name>` after migrating
them. Some colors, prefixes, and multiline mode are set by the startup snippet;
override those after startup, such as in `config.fish`. Restart Fish after
updating the configuration so old event handlers and bindings are not retained.
See [third-party notices](THIRD_PARTY_NOTICES.md) for attribution.

Run the isolated prompt and expansion checks from the repository root with
`python3 fish/tests/test_prompt_and_expansions.py` (requires Python 3, Fish,
and Git).

## Navigation and Neovim

| Command | Behavior |
| --- | --- |
| `repos [directory]` | Change to `$HOME/repos` or a child path. |
| `config [path]` | Change to `$HOME/repos/dotfiles` or a child path. |
| `dfzf` | Choose a file with `fzf --tmux` and enter its parent directory. |

See [`nvim/docs/keybindings.md`](../nvim/docs/keybindings.md) and
[`nvim/docs/workflows.md`](../nvim/docs/workflows.md) for editor usage.

## Git and Review Helpers

| Command | Behavior | Warning |
| --- | --- | --- |
| `gd1` | Show the latest commit against its parent, matching `preparebranchreview`. | Committed changes only; local changes are excluded. |
| `gdpr [base-ref]` | Show `HEAD` against `origin/HEAD`, falling back to `origin/main`, matching `prepareprreview`. | Does not fetch; local changes are excluded. |
| `git_stats [git-log-args...]` | Print chronological commit statistics. | Requires `awk`; output parsing expects Git’s English shortstat format. |
| `gh-starred` | List GitHub starred repositories. | Requires authenticated `gh`; no pagination is requested. |
| `gsw [query]` | Select and switch to a local branch with fzf. | Does not fetch. |
| `gch` | Select a remote-tracking branch and switch to or create its local tracking branch. | Does not fetch. |
| `cleangitbranch` | Select local branches and force-delete them. | Can delete unmerged branches; checked-out worktree branches are excluded. |
| `gri [count]` | Interactive rebase the last count commits, defaulting to one. | Rewrites history and may update related refs. |
| `temp [count]` | Create and switch to `temp`, then mixed-reset the last count commits (default: one). | Requires a clean tree, a named branch, and no existing `temp`; changes become unstaged and newly added files may become untracked. Accepts zero. |
| `tempstack` | Prepare the current stack layer on `temp`, stopping at the nearest older local branch tip on first-parent history. | Has the same requirements and effects as `temp`; fails without an older local branch tip. |

### Review preparation

These commands change Git state. Start on a named branch with a clean tree and
no existing `temp` branch:

```fish
preparebranchreview  # review the last commit
prepareprreview      # review against the local remote default branch
tempstack            # review commits above the nearest older local branch tip
```

They create `temp` and mixed-reset commits without changing the original branch.
They do not fetch; `prepareprreview` compares with the local remote default
branch. Afterward, inspect `git status` and `git diff`; new files can become
untracked.

When finished, run:

```fish
cleantemp
```

`cleantemp` discards tracked changes and untracked files without confirmation.
It asks before removing commits unique to `temp`. Save anything you need first;
do not use it as general cleanup.

Run the disposable Git repository checks for `tempstack` from the repository
root with `python3 fish/tests/test_tempstack.py` (requires Python 3 and Fish).

### Commit helpers

`gac` stages with `git add .` and commits; `gca` amends without staging; `gaca`
stages and amends. The amend helpers rewrite history.

### Node versions

Use mise for project-specific Node.js versions:

```fish
mise use node@22
mise ls
```

`mise use` writes the project tool selection to `mise.toml`. See `mise help`
for the complete command surface.

### Python projects

Use uv to manage project environments and run tools without activating a shell
environment:

```fish
uv sync
uv run pytest
```

Fish does not automatically activate a project's `.venv`.

## Abbreviations

The abbreviations in [`conf.d/abbreviations.fish`](conf.d/abbreviations.fish)
expand interactively; the Multipass abbreviation is available only when
Multipass is installed.

`tmks` terminates every session on the selected tmux server. `hda` attaches to
the running or recent Herdr session, and `hdks` stops the running Herdr server
and its panes.

## System and External Tools

| Command | Prerequisites and effects |
| --- | --- |
| `caffeinate` | Prevents sleep until Ctrl+C. On macOS it blocks idle, display, and disk sleep (closed-lid sleep still happens); on Linux it inhibits the lid switch through `systemd-inhibit` and, on GNOME, turns the display off via `org.gnome.Mutter.DisplayConfig` while the lid is closed. |
| `hd` | Requires `herdr`; starts a new Herdr workspace in the current directory (focusing it in place when already inside Herdr, or starting/attaching to the server otherwise). |
| `mp-mount <instance> <path>` | Requires Multipass, SSHFS, and an RSA or Ed25519 key pair; adds the public key to the guest and mounts `/`. |
| `theme` | Uses fzf to write Ghostty theme markers under the XDG config directory. |

`mp-mount` assumes the guest user is `ubuntu`. Unmount its filesystem with
`umount <path>` or `fusermount -u <path>`.

## Automatic Integrations

Startup loads the Nix daemon environment when available, then adds Nix profiles
and `~/.local/bin` before initializing Atuin and mise. The user profile takes
precedence over the system profile and `~/.local/bin`. Fish does not save these
paths as universal variables or mask the system `nix.fish`; nested shells can
duplicate paths, and Nix profiles can override tools from `nix shell` or
`nix develop`. Fish does not activate Python environments automatically.

Optional integrations and generated completions load only when their CLIs are
installed. Fish vi-mode and the local text expansions provide editing behavior.

Run the isolated startup checks with `python3 fish/tests/test_startup.py`
(requires Python 3 and Fish).
