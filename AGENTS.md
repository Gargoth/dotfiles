# Repository Guidance

## Scope

This repository contains personal configuration for Fish, Neovim, tmux,
Ghostty, Herdr, and related tools. These instructions apply to the whole
repository.

**This repository is public.** Never put internal, work-project, or
domain-specific names, PR/issue numbers, URLs, or examples in this repository.
Keep all skills, docs, and examples generic.

When working in this dotfiles repository, reading `~/.config` (or
`$XDG_CONFIG_HOME`) is authorized to inspect linked or adjacent tool
configuration. Keep edits inside this checkout unless explicitly asked.

Keep changes focused on the requested configuration or documentation. Preserve
unrelated work in the working tree. Do not run setup scripts, create symlinks in
the normal home directory, install system packages, or update the normal
Neovim installation as part of routine verification unless explicitly asked.

The main entry points are:

- `ubuntu_setup.sh` provisions Ubuntu 26.04 and performs privileged changes.
- `flake.nix` and `home.nix` define Home Manager outputs and packages.
- `tmux/tmux.conf` configures tmux; `home.nix` selects its plugins.
- `nvim/README.md` documents Neovim dependencies, verification, and upgrades.
- `fish/README.md` documents the public Fish command surface and shell hooks.

Generated Neovim sandbox state under `nvim/.task/` can contain directory
symlinks to the home directory. Exclude it from repository searches and do not
follow those links.

## Editing Conventions

- Use the main checkout directly when working on `main`; use session-owned
  worktrees for other branches.
- Proactively commit verified, logically cohesive slices directly to `main`
  without waiting for review, except proactive preference updates under
  `opencode/` (leave those uncommitted for review).
- Prefer the smallest change that preserves the existing configuration style.
- Keep static tool configuration in its own top-level directory and link it
  through Home Manager rather than embedding it in `home.nix`.
- Keep project-owned code separate from generated state and vendor-derived
  functions.
- Update user documentation when behavior or workflows change. Link to the
  authoritative code or configuration instead of duplicating maintained lists,
  defaults, or version pins; retain values needed for practical instructions.
- Do not describe optional tools as installed by the base setup unless the
  installer actually provisions them.
- Document destructive operations, confirmation behavior, scope, and recovery
  steps explicitly.
- Use ASCII unless the surrounding file already requires another character set.
- Keep shared shell and terminal configuration portable across Linux and macOS.
  Do not introduce unconditional OS-specific executable paths; use portable
  discovery with guarded platform-specific fallbacks and document prerequisites.

## Neovim

Keep the editor selection and verification in sync when changing versions:

- `home.nix` installs the daily editor from the flake's pinned nixpkgs.
- `nvim/mise.toml` pins the verification editor.
- `nvim/tests/config_spec.lua` rejects version drift.

Neovim is initialized in `nvim/init.lua` and loads modular lazy.nvim specs from
`nvim/lua/plugins/`. Plugin revisions are recorded in `nvim/lazy-lock.json`.
Add or change plugins through a focused spec and review the resulting lockfile
change deliberately. Do not allow ordinary verification to update plugins or
the user’s normal data directory.

Mason owns language-server selection, installation, and versions. `mason-lspconfig`
enables installed servers that it maps to `nvim-lspconfig`; project overrides live
in `nvim/after/lsp/<name>.lua`. Do not add a configured LSP install list or pin
server versions in the config. Standalone tools and formatters remain pinned in
`nvim/lua/tools/packages.lua` and are installed on demand by
`nvim/lua/tools/install.lua`.

The `nvim-lspconfig` plugin remains a source of server definitions, but its
legacy `require('lspconfig').SERVER.setup(...)` configuration API is deprecated.
Use Neovim’s native `vim.lsp.config` and `vim.lsp.enable` model. Follow this
repository’s existing pattern: put server overrides in `nvim/after/lsp/<name>.lua`
and let Mason enable installed servers. Do not use legacy setup calls.

Formatting is configured by `nvim/lua/plugins/conform-nvim.lua`; the startup
format-on-save setting is in `nvim/lua/globals.lua`. Preserve formatter
alternatives, ordered pipelines, and on-demand installation behavior when
changing formatters or filetypes.

Follow `nvim/.stylua.toml` for Lua formatting.

## Verification

Run Neovim checks from `nvim/`, using the pinned mise tools:

```sh
mise trust
mise install
mise exec -- task setup
mise exec -- task test:install # Before the first check; requires network
mise exec -- task check
mise exec -- task doctor
```

Use `mise exec -- task test:install` when changing first-use installation,
retry, or recovery behavior. It requires network access and resets only the
sandbox’s Python tools. `mise exec -- task check:full` combines the fast and
fresh-install checks. Run verification tasks sequentially because they share an
exclusive sandbox lock. Report commands that were not run or were blocked; do
not claim unexecuted checks passed.

Verify Home Manager changes with
`nix build .#homeConfigurations.<name>.activationPackage`, using `mac` on macOS,
`ubuntu-server` for personal Ubuntu servers, `ubuntu-desktop` for personal
Ubuntu desktops, or `work` for the work laptop. Builds do not activate the
configuration; activation and switches change the home directory.

Fish has no equivalent test harness. For Fish changes, at minimum inspect the
function’s syntax and exercise behavior in a disposable repository or temporary
directory when the change affects Git state, files, processes, or credentials.
Do not test destructive helpers against the user’s real repositories or keys.

Spend sidebar plugin tests run offline with Node:

```sh
node --test opencode/plugins/spend/*.test.mjs
```

They use a committed Go catalog fixture and need no network or OpenCode service.
See `opencode/plugins/spend/README.md` for behavior, configuration, and known
limits.

## Documentation

Keep the root README, Fish and Neovim guides, and workflows aligned with the
code. Verify uncertain behavior before documenting it. Link to dependency pins
and keep test limits clear; Mason registry and transitive packages are not fully
locked.
