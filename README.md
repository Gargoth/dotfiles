# Dotfiles

Personal config for Fish, Neovim, tmux, Ghostty, Herdr, and related tools.
Setup targets Ubuntu 26.04; Fish helpers also support macOS.

## Setup

Home Manager installs shared packages ([`home.nix`](home.nix)) and links config
under `$XDG_CONFIG_HOME` (default `~/.config`). Keep this checkout at
`~/repos/dotfiles` (moving it requires updating [`home.nix`](home.nix) and
[`ubuntu_setup.sh`](ubuntu_setup.sh)). Hosts and accounts are defined in
[`flake.nix`](flake.nix).

Apply changes to `flake.nix` or `home.nix` with
`home-manager switch --flake .#<name>`. Home Manager moves conflicting files
aside with `.hm-backup`; review them before deleting.

### Ubuntu 26.04

Run as your normal user (not root) from `~/repos/dotfiles`:

```sh
./ubuntu_setup.sh ubuntu # personal machine
./ubuntu_setup.sh work   # work laptop
./ubuntu_setup.sh --help
```

Requires x86_64 Ubuntu, an existing user with the configured home, Git on
`PATH`, tracked `flake.nix`, `home.nix`, and `flake.lock`, and cached sudo
(`sudo -v` first). Setup never prompts and stops if sudo expires. Before making
changes, it checks your account, checkout, and tracked flake files (reading the
`mkHome` line in `flake.nix` directly since Nix may not be installed yet). It
then runs a full APT upgrade (keeping existing configs and restarting affected
services), activates Home Manager, and tries to set Fish as the login shell. It
does not remove Ubuntu's Fish package.

Record your current shell first with `getent passwd "$USER"`. If changing the
login shell fails, setup exits after Home Manager finishes; check whether it
changed. For an authd account, set Fish manually if wanted:

```sh
sudo authctl user set-shell "$USER" "$HOME/.nix-profile/bin/fish"
```

Restore your previous shell with (leaves Fish in `/etc/shells`):

```sh
sudo authctl user set-shell "$USER" /path/to/recorded-shell # authd account
sudo chsh -s /path/to/recorded-shell "$USER"                # local account
```

Run `bash tests/ubuntu_setup_test.sh` for isolated setup tests (offline Home
Manager checks require Nix and the pinned inputs).

### macOS

```sh
curl -fsSL https://install.determinate.systems/nix | sh -s -- install
nix build .#homeConfigurations.mac.activationPackage
./result/activate
```

Update later with `home-manager switch --flake .#mac`.

### Optional tools

Home Manager installs `mise`, `uv`, and `pipx`; install Volta and any tools
managed by those managers separately (Volta shims are not added to `PATH`). Sign
in with `gh` before using [tuicr](https://github.com/agavra/tuicr)
([`tuicr/config.toml`](tuicr/config.toml)).

## OpenCode

Install OpenCode separately. Home Manager links selected files into
`$XDG_CONFIG_HOME/opencode` (must be a real directory outside this repo, not a
symlink) and leaves other files alone.

- **Models:** Each host links its defaults from `opencode/machines/` as
  `opencode.json` (mapped in [`flake.nix`](flake.nix)). Edit that machine file
  directly to change models, and sign in to its provider. On the work host, use
  `/work-provider copilot` or `/work-provider openrouter` to switch the provider
  for all configured models. It maps to matching provider model IDs and stops if
  any exact match is unavailable; the change applies to new sessions.
- **MCP servers:** Configured per machine in the linked machine file; the
  work host preconfigures `atlassian` and `figma`. Add more with
  `opencode mcp add --global` (writes to the linked machine file).
- **Skills:** `element-screenshots` also needs its CLI and Chromium.

## Herdr

Home Manager links [`herdr/config.toml`](herdr/config.toml) and OpenCode
integration files under `opencode/`; other Herdr state is unmanaged. Saving
settings in Herdr or running `herdr integration install opencode` edits those
linked repo files. OpenCode's settings UI replaces `cli.json` with a regular
file, so edit `opencode/cli.json` here instead. After upgrading Herdr, rerun
`herdr integration install opencode`, commit the changes, and add any new files
to `opencodeEntries` in [`home.nix`](home.nix).

New panes use Fish when on `PATH`. Reload settings with `Ctrl+B`, then `R`
(`Shift+R`); initial sidebar state applies on next launch. See
[`herdr/config.toml`](herdr/config.toml) for shortcuts and theme settings.

## tmux

Config is in [`tmux/tmux.conf`](tmux/tmux.conf); plugins are in
[`home.nix`](home.nix) (apply with `home-manager switch`). New windows use Fish
when found without changing your login shell. macOS uses
`reattach-to-user-namespace` for clipboard support when installed.

## Checks

```sh
make check     # ruff, ty, shellcheck, fish syntax, pytest
make test      # pytest
make lint      # ruff
make typecheck # ty
```

Shell scripts are checked with ShellCheck and every `*.fish` file with
`fish --no-execute`.

## Guides

- [Fish user guide](fish/README.md)
- [Neovim setup and verification](nvim/README.md) (isolated mise/Task checks;
  does not touch your normal Neovim install)
- Neovim [keybindings](nvim/docs/keybindings.md) and
  [workflows](nvim/docs/workflows.md)
