# Fish User Guide

Fish config and autoloaded functions. [Home Manager](../home.nix) installs
packages and links this directory; [`../ubuntu_setup.sh`](../ubuntu_setup.sh)
targets x86_64 Ubuntu 26.04. Missing optional CLIs only affect the helpers that
need them. Start a new Fish shell after activating changes.

- `functions/` -- autoloaded commands and internal helpers
- `conf.d/` -- startup environment, integrations, abbreviations, and prompt
- `completions/` -- lazy loaders and static completion copies

## Prompt and text expansions

The prompt shows path, Git status (checked after a synchronous Git root check,
then refreshed in the background), virtual environment, command duration, and
failure status. In vi insert mode (or default mode with default bindings),
`...` expands to `../..` (extra dots add `/..`), `!!` recalls the last command,
and `!$` recalls its last argument.

Override startup colors, prefixes, or multiline mode in `config.fish`, and
restart Fish after updates so old handlers are cleared. See
[third-party notices](THIRD_PARTY_NOTICES.md).

Test from the repo root (needs Python 3, Fish, Git):
`python3 fish/tests/test_prompt_and_expansions.py`.

## Navigation and Neovim

| Command | Behavior |
| --- | --- |
| `repos [directory]` | Jump to `$HOME/repos` or a subfolder. |
| `config [path]` | Jump to `$HOME/repos/dotfiles` or a subfolder. |
| `dfzf` | Pick a file with `fzf --tmux` and cd to its folder. |

See Neovim [keybindings](../nvim/docs/keybindings.md) and
[workflows](../nvim/docs/workflows.md).

## Git and review helpers

| Command | Behavior | Notes and warnings |
| --- | --- | --- |
| `gd1` | Diff latest commit against its parent. | Committed changes only. |
| `gdpr [base-ref]` | Diff `HEAD` against `origin/HEAD` (fallback `origin/main`). | Does not fetch; committed changes only. |
| `git_stats [git-log-args...]` | Print commit stats over time. | Needs `awk` and English Git output. |
| `gh-starred` | List starred GitHub repos. | Needs logged-in `gh`; no pagination. |
| `gsw [query]` | Pick and switch to a local branch with fzf. | Does not fetch. |
| `gch` | Pick a remote branch and switch to or create a local tracking branch. | Does not fetch. |
| `cleangitbranch` | Pick local branches and force-delete them. | **Destructive:** can delete unmerged branches; skips checked-out worktree branches. |
| `gri [count]` | Interactive rebase of the last `count` commits (default 1). | Rewrites history and may update related refs. |
| `temp [count]` | Create `temp` and mixed-reset the last `count` commits (default 1; accepts 0). | Needs a clean tree, named branch, and no `temp` branch. Changes become unstaged and new files untracked. |
| `tempstack` | Like `temp`, resetting to the nearest older local branch tip on first-parent history. | Same requirements/effects as `temp`; fails if none exists. |

### Review preparation

Start on a named branch with a clean tree and no existing `temp` branch:

```fish
preparebranchreview  # review the last commit
prepareprreview      # review against the local remote default branch (no fetch)
tempstack            # review commits above the nearest older local branch tip
```

These create `temp` and mixed-reset commits without changing your original
branch; inspect `git status` and `git diff` afterward (new files may become
untracked). When finished, run `cleantemp`.

**Destructive:** `cleantemp` deletes tracked changes and untracked files without
asking, and prompts only before removing commits unique to `temp`. Save
anything you need first; do not use it as general cleanup.

Test `tempstack` from the repo root (needs Python 3, Fish):
`python3 fish/tests/test_tempstack.py`.

### Commit helpers

`gac` runs `git add .` and commits; `gca` amends without staging; `gaca` stages
and amends. Amend helpers rewrite history.

## Project tools

- **Node.js (mise):** `mise use node@22` (writes `mise.toml`) and `mise ls`
  (see `mise help`).
- **Python (uv):** `uv sync` and `uv run pytest`. Fish does not auto-activate
  `.venv`.

## Abbreviations

Defined in [`conf.d/abbreviations.fish`](conf.d/abbreviations.fish) (Multipass
abbreviations load only when Multipass is installed).

- `tmks` kills every session on the default tmux server.
- `hda` attaches to the running or recent Herdr session.
- `hdks` stops the running Herdr server and all its panes.

## System and external tools

| Command | Requirements and behavior |
| --- | --- |
| `caffeinate` | Prevents sleep until `Ctrl+C`. macOS blocks idle, display, and disk sleep (not closed-lid sleep). Linux uses `systemd-inhibit` for the lid switch and, on GNOME, turns the display off via `org.gnome.Mutter.DisplayConfig` while closed. |
| `hd` | Needs `herdr`. Opens a Herdr workspace in the current folder (focusing it if already in Herdr, or starting/attaching otherwise). |
| `mp-mount <instance> <path>` | Needs Multipass, SSHFS, and an RSA/Ed25519 key. Adds the public key to the `ubuntu` guest and mounts `/`. Unmount with `umount <path>` or `fusermount -u <path>`. |
| `ocprofile [profile]` | Switches `$XDG_CONFIG_HOME/opencode/opencode.json` to a tracked profile under `profiles/`. Needs Home Manager profile links; no argument uses `fzf`. |
| `theme` | Uses fzf to write Ghostty theme markers under `$XDG_CONFIG_HOME`. |

## Startup and integrations

Startup loads the Nix daemon environment if present, then prepends the Nix user
profile, system profile, and `~/.local/bin` before initializing Atuin and mise.
Paths are not saved as universal variables and do not mask system `nix.fish`,
so nested shells can duplicate paths and Nix profiles can shadow tools from
`nix shell` or `nix develop`. Python environments are not auto-activated.
Optional integrations and completions load only when their CLIs are installed.

Test startup from the repo root (needs Python 3, Fish):
`python3 fish/tests/test_startup.py`.
