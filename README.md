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
`AGENTS.md`, `plugins/`, and `skills/` individually under
`$XDG_CONFIG_HOME/opencode` (or `~/.config/opencode`). Existing conflicts are
preserved as numbered `.backup` siblings; unrelated files and directories are
left alone. The target directory must be a real directory outside this checkout,
not a symlink. Changes through the links update the checkout. The workspace
boundaries previously in a separate instructions file are part of `AGENTS.md`.

Setup creates a private, regular `opencode.json` if one does not already exist;
existing contents are never overwritten. Existing private files must not be
accessible to group or others; if necessary, run
`chmod 600 "$XDG_CONFIG_HOME/opencode/opencode.json"` (or use
`~/.config/opencode/opencode.json` when `XDG_CONFIG_HOME` is unset). Keep local
MCP servers and credentials there, not in the tracked `opencode.jsonc`. OpenCode
2.3.2 reads both files and
`opencode mcp add --global` writes to `opencode.json` when it exists. Do not
remove that file: without it, OpenCode may write MCP settings to the tracked
file. Git ignore is only a backstop, not protection against `git add -f`, direct
edits to tracked files, or future OpenCode behavior changes. Review diffs before
committing and use environment variables or OAuth for credentials.

On a machine with an existing `opencode.jsonc`, the linker backs it up and
activates the shared version; existing MCP settings in the backup are not
automatically active. To keep them, copy just the `mcp` section into the private
`opencode.json` using an editor, preserving any existing private settings. Keep
the backup private: it may contain credentials. Existing `skills/` and `plugins/`
directories are also backed up and stop loading; compare them with the linked
directories and manually restore any entries you still need. To undo a link,
remove the individual symlink and rename its corresponding `.backup` sibling
back to the original name. Do not remove the private `opencode.json` when
restoring other files. Review backups and the private file before deleting either.

The configured models require a signed-in GitHub Copilot provider with access
to those models. OpenCode installs the unpinned `@dietrichgebert/ponytail`
plugin separately; network access is needed and its version can change. The
element-screenshots skill additionally requires its CLI and Chromium; the base
setup does not install them.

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
