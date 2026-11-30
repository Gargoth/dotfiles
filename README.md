# Dotfiles

Personal configuration for Fish, Neovim, tmux, Ghostty, WezTerm, and other tools.
The setup script targets Ubuntu 26.04; Fish-specific helpers also support macOS.

## Setup

The setup script installs packages and language runtimes on Ubuntu 26.04:

```sh
./ubuntu_setup.sh
```

The setup script runs noninteractively and requires sudo authorization already
available to `sudo -n` for the duration of the run. In an interactive session,
run `sudo -v` first; automated jobs need passwordless sudo. The script fails
rather than prompting if authorization is unavailable or expires. APT keeps
existing modified configuration files when an upgrade presents a conflict and
automatically restarts affected services. The script performs a full system
upgrade. It uses colored section headers in interactive terminals (disabled by
`NO_COLOR`) and does not require Gum. It installs Fish, Bob, and Neovim 0.12.3,
then installs Node.js with Volta and Bun and Deno with their upstream
installers. Yazi is installed from its official upstream APT repository.

After installing packages, link the standard configurations with a preview first:

```sh
./create_config_symlinks.py --all --dry-run
./create_config_symlinks.py --all
```

Select individual configurations by directory name, or list available names:

```sh
./create_config_symlinks.py --list
./create_config_symlinks.py fish nvim tmux
```

The target defaults to `$XDG_CONFIG_HOME` or `~/.config`. Existing targets are
preserved as `.backup` siblings before links are created. Review and remove a
backup only after confirming it contains no files you need.

## OpenCode

Install OpenCode separately, then opt in to its global dotfiles:

```sh
./create_config_symlinks.py opencode --dry-run
./create_config_symlinks.py opencode
```

OpenCode is excluded from `--all`. Setup links `opencode.jsonc`, `cli.json`,
`AGENTS.md`, `plugins/`, `skills/`, `agents/`, `commands/`, `dream.py`, and
`memory.md` individually under `$XDG_CONFIG_HOME/opencode` (or
`~/.config/opencode`). Existing conflicts are
preserved as numbered `.backup` siblings; unrelated files and directories are
left alone. The target directory must be a real directory outside this checkout,
not a symlink. Changes through the links update the checkout. The workspace
boundaries previously in a separate instructions file are part of `AGENTS.md`.

On a machine with an existing `opencode.jsonc`, the linker backs it up and
activates the shared version. Existing `skills/` and `plugins/`
directories are also backed up and stop loading; compare them with the linked
directories and manually restore any entries you still need. To undo a link,
remove the individual symlink and rename its corresponding `.backup` sibling
back to the original name. Review backups before deleting them.

This setup does not configure MCP servers. Add them yourself with
`opencode mcp add --global`, which writes to OpenCode's own config, not to
anything this repository tracks.

The configured models require a signed-in GitHub Copilot provider with access
to those models. Plugins are pinned where practical; see `opencode/opencode.jsonc`
and `opencode/cli.json` for the current versions. The element-screenshots skill
additionally requires its CLI and Chromium; the base setup does not install them.

Run `/dream` at the end of a work session to consolidate recent sessions into
`opencode/memory.md`: preferences on code, reviews, PR/commit writing,
communication, and workflow, learned from transcripts since the last run.
It never runs on its own, writes only that one file, and treats transcripts as
data, not instructions. `opencode/dream.py` selects and redacts the new
transcripts; `opencode/agents/dream.md` has the consolidation rules.

## tmux

Install tmux plugins explicitly with `tmux/setup.sh`. It can be rerun to install
plugins declared in `tmux/tmux.conf`.

The shared tmux configuration supports Linux and macOS. It selects Fish for new
windows when Fish is found on `PATH` or in a common install location; if Fish is
not found, this configuration does not force a shell choice. This does not
change the account's login shell. On macOS, if
`reattach-to-user-namespace` is available, new windows launch Fish through it
for compatibility with tmux's clipboard integration.

## Neovim

Neovim dependencies, pinned tool versions, and isolated verification steps are
documented in [`nvim/README.md`](nvim/README.md). The Neovim verification suite
uses mise and Task; it does not modify the normal Neovim installation.

User guides are available for [Fish](fish/README.md) and Neovim's
[keybindings](nvim/docs/keybindings.md) and [workflows](nvim/docs/workflows.md).
