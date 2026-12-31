# Dotfiles

Personal config for Fish, Neovim, tmux, Ghostty, Herdr, OpenCode, and
Antigravity. Setup targets Ubuntu 26.04 on x86_64; Fish helpers also support
macOS.

## Setup

Home Manager installs shared packages ([`home.nix`](home.nix)) and links config
under `$XDG_CONFIG_HOME` (default `~/.config`). Linux desktop configuration lives
in [`desktop.nix`](desktop.nix), enabled only for `ubuntu-desktop` and `work`;
`mac` and `ubuntu-server` skip it. Keep this checkout at `~/repos/dotfiles`
(moving it requires updating [`home.nix`](home.nix),
[`desktop.nix`](desktop.nix), and [`ubuntu_setup.sh`](ubuntu_setup.sh)). Hosts
and accounts are defined in [`flake.nix`](flake.nix).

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
`.hm-backup` file. [`desktop.nix`](desktop.nix) links `niri/config.kdl` and
`niri/swap-workspaces.sh`; DMS shell settings and generated
`~/.config/niri/dms/` files stay unmanaged. If DMS generated `dms/outputs.kdl`,
it overrides the tracked output geometry. Home Manager moves a pre-existing
`~/.config/niri/config.kdl` to `.hm-backup`; review it before deleting.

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

### macOS

```sh
curl -fsSL https://install.determinate.systems/nix | sh -s -- install
nix build .#homeConfigurations.mac.activationPackage
./result/activate
```

Update later with `home-manager switch --flake .#mac`.

### Optional tools

Home Manager installs `mise` and `uv`; install any tools managed by them
separately. Sign in with `gh` before using [tuicr](https://github.com/agavra/tuicr)
([`tuicr/config.toml`](tuicr/config.toml)).

## AI Agents (`ai/`, `opencode/`, `antigravity/`)

Shared rules and skills live under [`ai/`](ai) as the single source of truth:

- [`ai/AGENTS.md`](ai/AGENTS.md): tool-agnostic global instructions, linked to
  both `~/.config/opencode/AGENTS.md` and `~/.gemini/config/AGENTS.md`.
- [`ai/skills/`](ai/skills): shared skills (including workflow skills such as
  `address-review`, `branch-cleanup`, `copilot-triage`, `refine`, and
  `weekly-report`), linked to OpenCode and registered in
  [`antigravity/skills.json`](antigravity/skills.json).

**OpenCode:** Install separately. Home Manager links selected files from
[`opencode/`](opencode) into `$XDG_CONFIG_HOME/opencode` (must be a real
directory outside this repo) and creates the active profile symlink at
`opencode.json` when missing.

- **Models:** Tracked profiles under `opencode/profiles/` define the models. Run
  `ocprofile <profile>` (or `ocprofile` to pick with `gum`) to switch between
  `personal`, `work-copilot`, and `work-openrouter` without editing tracked
  files. Defaults are `personal` on `mac`, `ubuntu-server`, and
  `ubuntu-desktop`, and `work-copilot` on `work`. Use `/reload` in an open
  session if needed.
- **MCP servers:** `work-copilot` and `work-openrouter` preconfigure `atlassian`
  and `figma`; `personal` has none.
- **Commands & skills:** OpenCode slash commands in `opencode/commands/` wrap
  `ai/skills/` where shared; `go`, `handover`, `pr-writeup`, and `remember`
  live alongside them. The `element-screenshots` skill also needs its CLI and
  Chromium.

**Antigravity:** Install separately. Home Manager links static config under
[`antigravity/`](antigravity) (adapter rule, custom agents, `skills.json`,
Herdr session hook, and the optional `Catppuccin Mocha` CLI theme) into
`~/.gemini/`, keeping `settings.json`, `mcp_config.json`, and `config.json`
unmanaged. When a host's default profile defines `mcp.servers`,
[`home.nix`](home.nix) also generates a declarative
`~/.gemini/config/plugins/opencode-mcp/` plugin (so `work` gets `atlassian` and
`figma` automatically while `mac`/`ubuntu-server`/`ubuntu-desktop` stay empty).

## Herdr

Home Manager links [`herdr/config.toml`](herdr/config.toml),
[`herdr/scripts/`](herdr/scripts), OpenCode integration files under
`opencode/`, and the Antigravity CLI session hook at
[`antigravity/hooks/herdr-agent-state.sh`](antigravity/hooks/herdr-agent-state.sh);
other Herdr state is unmanaged. OpenCode's settings UI replaces `cli.json` with
a regular file, so edit `opencode/cli.json` here instead. After upgrading
Herdr, rerun `herdr integration install opencode`, regenerate
`antigravity/hooks/herdr-agent-state.sh` (from
`herdr integration install antigravity-cli` in a temporary `HOME`), commit the
changes, and add any new files to `opencodeEntries` or
`antigravityConfigEntries` in [`home.nix`](home.nix).

New panes use Fish when on `PATH`. Reload settings with `Ctrl+B`, then `R`
(`Shift+R`); initial sidebar state applies on next launch.

## tmux

Config is in [`tmux/tmux.conf`](tmux/tmux.conf); plugins and `default-shell`
(Fish) are generated at `~/.config/tmux/plugins.conf` by [`home.nix`](home.nix).

## Checks

GitHub Actions runs repository checks and Lua formatting in
[`.github/workflows/ci.yml`](.github/workflows/ci.yml), and runs Home Manager
evaluation (`mac`, `ubuntu-server`, `ubuntu-desktop`, `work`) plus Linux
activation package builds in
[`.github/workflows/nix.yml`](.github/workflows/nix.yml) when Nix or setup
files change. Run locally with:

```sh
make check         # lint, format-check, typecheck, shellcheck, fish-check, test, opencode-test
make test          # pytest + bash tests/ubuntu_setup_test.sh
make opencode-test # node --test on OpenCode plugin helpers
make lint          # ruff check
make format-check  # ruff format --check
make typecheck     # ty check
```

Check Neovim Lua formatting with `stylua --check nvim`.

## Guides

- [Fish user guide](fish/README.md)
- [Neovim guide](nvim/README.md)
- [OpenCode spend sidebar plugin](opencode/plugins/spend/README.md)
