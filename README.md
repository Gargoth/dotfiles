# Dotfiles

Personal config for Fish, Neovim, tmux, Ghostty, Herdr, and related tools.
Setup targets Ubuntu 26.04; Fish helpers also support macOS.

## Setup

Home Manager installs shared packages ([`home.nix`](home.nix)) and links config
under `$XDG_CONFIG_HOME` (default `~/.config`). Linux desktop configuration lives
in [`desktop.nix`](desktop.nix), enabled only for `ubuntu-desktop` and `work`;
`mac` and `ubuntu-server` skip it. Keep this checkout at `~/repos/dotfiles`
(moving it requires updating [`home.nix`](home.nix),
[`desktop.nix`](desktop.nix), and [`ubuntu_setup.sh`](ubuntu_setup.sh)). Hosts
and accounts are defined in
[`flake.nix`](flake.nix).

Apply changes to `flake.nix`, `home.nix`, or `desktop.nix` with
`home-manager switch --flake .#<name>`. Home Manager moves conflicting files
aside with `.hm-backup`; review them before deleting.

### Ubuntu 26.04

Run as your normal user (not root) from `~/repos/dotfiles`:

```sh
./ubuntu_setup.sh ubuntu-server  # personal server
./ubuntu_setup.sh ubuntu-desktop # personal desktop
./ubuntu_setup.sh work           # work laptop
./ubuntu_setup.sh --help
```

Requires x86_64 Ubuntu, an existing user with the configured home, Git on
`PATH`, tracked `flake.nix`, `home.nix`, `desktop.nix`, `flake.lock`, and (for
`work`) tracked `dms/pam/dankshell`, plus cached sudo (`sudo -v` first).
`ubuntu-server` and `ubuntu-desktop` do not need `dms/pam/dankshell`. Setup
never prompts and stops if sudo expires. Before making changes, it checks your
account, checkout, and tracked flake files (reading the selected `mkHome` block
in `flake.nix` directly since Nix may not be installed yet). It then runs a full
APT upgrade (keeping existing configs and restarting affected services), runs
desktop setup and (for `work`) installs the PAM file before Home Manager
activation where applicable, activates Home Manager, and tries to set Fish as
the login shell. It does not remove Ubuntu's Fish package.

Desktop targets (`ubuntu-desktop` and `work`) install `dms`, `niri`, and
`ghostty` from APT after adding `ppa:duxlabs/dux-repo` and `ppa:duxlabs/dms`
(requires `software-properties-common`). `ppa:duxlabs/dux-repo` also provides
newer Ghostty updates, so Ghostty may update from that PPA instead of Ubuntu's
archive. `ubuntu-server` and `mac` skip desktop setup.

When `$XDG_CONFIG_HOME/niri/config.kdl` and `$XDG_CONFIG_HOME/niri/dms/`
(default `~/.config/niri/...`) are both absent, setup seeds the missing DMS
Niri includes with `TERMINAL=ghostty dms setup headless --compositor niri
--skip-existing --no-systemd`, then removes only the generated stock
`config.kdl` so Home Manager links the tracked one without an extra
`.hm-backup` file. [`desktop.nix`](desktop.nix) links only `niri/config.kdl`;
DMS shell settings and generated `~/.config/niri/dms/` files stay unmanaged. If
DMS generated `dms/outputs.kdl`, it overrides the tracked output geometry. Home
Manager moves a pre-existing `~/.config/niri/config.kdl` to `.hm-backup`;
review it before deleting.

`work` installs `/etc/pam.d/dankshell` from tracked `dms/pam/dankshell`,
overwriting any existing file. It uses authd's native PAM module because forked
PAM helpers deadlock on authd accounts, and it has no local-password fallback.
`ubuntu-desktop` keeps DMS's default local authentication so local accounts
still work. GDM and Ubuntu GNOME stay untouched as fallback. If the DMS lock
screen cannot authenticate, run `dms ipc call lock unlock` from another logged-in
terminal or TTY, or choose Ubuntu GNOME in GDM.

Record your current shell first with `getent passwd "$USER"`. If `chsh` fails,
setup tries `authctl user set-shell` when `authctl` is available. If it cannot
change the shell, setup exits after Home Manager finishes and prints manual
guidance; check whether the shell changed with `getent passwd`. For an
authd-managed account, set Fish manually with:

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

- **Models:** Tracked profile files under `opencode/profiles/` define the models.
  Run `ocprofile <profile>` (or `ocprofile` to pick with `gum`) to switch between
  `personal` (OpenCode Go DeepSeek V4.1 Flash, with standard Flash high
  reasoning for `plan` and fast Flash high reasoning for `reviewer`),
  `work-copilot`, and `work-openrouter`. The active profile is an untracked
  symlink at `$XDG_CONFIG_HOME/opencode/opencode.json`
  pointing to `profiles/<profile>.json`, so switching never edits tracked files.
  Home Manager creates the link when it is missing, defaulting to `personal` on
  `mac`, `ubuntu-server`, and `ubuntu-desktop`, and `work-copilot` on the work
  host. New sessions use the changed
  defaults; use `/reload` in an open session if needed. Sign in to each profile's
  provider.
- **MCP servers:** `work-copilot` and `work-openrouter` preconfigure `atlassian`
  and `figma`; `personal` has none. Edit the profile file to add or change
  servers.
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
