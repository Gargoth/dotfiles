# Dotfiles

Personal configuration for Fish, Neovim, tmux, Ghostty, Herdr, and other tools.
The setup script targets Ubuntu 26.04; Fish-specific helpers also support macOS.

## Setup

Home Manager installs shared tools and links configuration under
`$XDG_CONFIG_HOME` (default `~/.config`). Keep the checkout at
`~/repos/dotfiles`; changing it requires updates to `home.nix` and
`ubuntu_setup.sh`. Available outputs and their accounts are defined in
[`flake.nix`](flake.nix).

After changing `flake.nix` or `home.nix`, apply the matching output with
`home-manager switch --flake .#<name>`.

On Ubuntu 26.04, run setup as the configured user—not root—from
`~/repos/dotfiles`:

```sh
./ubuntu_setup.sh ubuntu # personal machine
./ubuntu_setup.sh work   # work laptop
./ubuntu_setup.sh --help
```

Setup requires x86_64 Ubuntu, an existing account with the configured home, and
sudo access that does not prompt (`sudo -v` first in an interactive session).
Setup never prompts and stops if sudo access expires. It checks the account,
checkout, and tracked flake files before system changes, then performs a full
APT upgrade, activates Home Manager, and attempts to set Fish as the login
shell. APT keeps existing config files and restarts affected services. Setup
does not remove Ubuntu's Fish package.

The preflight needs Git on `PATH` and readable, tracked `flake.nix`, `home.nix`,
and `flake.lock`. It reads the selected literal `mkHome` line from `flake.nix`
because Nix may not yet be installed. Missing, duplicate, or unsupported
declarations fail early; imported Nix modules are not evaluated. Git-backed
flakes include edits to tracked files, not untracked files. Keep the line format
and its preflight check in sync.

Before setup, note your current shell with `getent passwd "$USER"`. If changing
the login shell fails, setup exits after Home Manager activation; check whether
it changed. The Fish entry may already be in `/etc/shells`. For an authd-managed
account, change the shell manually only if desired:

```sh
sudo authctl user set-shell "$USER" "$HOME/.nix-profile/bin/fish"
```

To restore it, use the recorded shell path:

```sh
sudo authctl user set-shell "$USER" /path/to/recorded-shell # authd account
sudo chsh -s /path/to/recorded-shell "$USER"                # local account
```

This does not remove Fish from `/etc/shells`.

Home Manager's package selection is in [`home.nix`](home.nix). Install tools
managed by Volta, mise, uv, and pipx separately; Volta shims are not added to
`PATH` automatically. Sign in with `gh` before using
[tuicr](https://github.com/agavra/tuicr); its configuration is in
[`tuicr/config.toml`](tuicr/config.toml).

Run `bash tests/ubuntu_setup_test.sh` for isolated setup checks. Offline
Home Manager evaluation requires Nix and the pinned inputs.

On macOS, install Nix, then build and activate:

```sh
curl -fsSL https://install.determinate.systems/nix | sh -s -- install
nix build .#homeConfigurations.mac.activationPackage
./result/activate
```

Later changes: `home-manager switch --flake .#mac`. Home Manager moves
conflicting files aside with an `.hm-backup` suffix; review them before removal.

## OpenCode

Install OpenCode separately. Home Manager links selected files under
`$XDG_CONFIG_HOME/opencode` and leaves unrelated files alone; the target must be
a real directory outside this checkout, not a symlink. Review `.hm-backup`
conflicts before removal. MCP servers are not configured; add them with
`opencode mcp add --global`, which writes to the selected machine file. Home
Manager links the host's model defaults from `opencode/machines/` as
`opencode.json`: `work` uses GitHub Copilot, other hosts use OpenCode Go. Edit
that machine file to change its models (no switch needed); the host mapping is
in `home.nix`. Sign in to the matching provider on each machine. The
element-screenshots skill also needs its CLI and Chromium. `/dream` runs only on
request, redacts recent sessions, treats transcripts as data, and writes only
`opencode/memory.md` (see `opencode/agents/dream.md`).

## Herdr

Home Manager links [`herdr/config.toml`](herdr/config.toml) and the OpenCode
integration files under `opencode/`; other Herdr state stays unmanaged. Settings
saved in Herdr and `herdr integration install opencode` modify those linked
repository files. OpenCode's own settings UI instead replaces `cli.json` with a
regular file, so make preference changes in `opencode/cli.json` here. Review any
`.hm-backup` conflict before removing it. After upgrading Herdr, reinstall that
integration and commit the resulting changes, adding any new files it creates to
`opencodeEntries`.
New panes use Fish when it is on `PATH`; existing panes keep their current shell.
Reload client and server settings in Herdr with `Ctrl+B`, then `R` (Shift+R);
the initial sidebar state applies on the next launch.

Press `Ctrl+B`, then `b` to toggle the sidebar. `Ctrl+B`, then `Ctrl+N` or
`Ctrl+P` switches tabs; `Ctrl+B`, then `)` or `(` switches workspaces;
`Ctrl+B`, then `'`/`Ctrl+'` or `;`/`Ctrl+;` jumps between agents. `Ctrl+B`, then `Alt+R` or
`Alt+Y` opens `tuicr` or `yazi` in a modal popup. Herdr inherits the host
terminal palette via `theme.name = "terminal"`.

## tmux

Home Manager installs the tmux plugins. Add plugins in `home.nix` and run
`home-manager switch`. The shared config uses Fish for new windows when found;
it does not change the login shell. macOS uses
`reattach-to-user-namespace` for clipboard support when available.

## Checks

```sh
make check     # ruff, ty, shellcheck, fish syntax, pytest
make test      # pytest
make lint      # ruff
make typecheck # ty
```

Shell scripts are checked with ShellCheck and every `*.fish` file is parsed with
`fish --no-execute`. The Neovim configuration has its own isolated suite in
[`nvim/README.md`](nvim/README.md).

## Neovim

See [`nvim/README.md`](nvim/README.md) for Neovim prerequisites and
verification. Its checks use mise and Task without changing your normal Neovim
installation.

User guides are available for [Fish](fish/README.md) and Neovim's
[keybindings](nvim/docs/keybindings.md) and [workflows](nvim/docs/workflows.md).
