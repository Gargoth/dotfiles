# Repository Guidance

## Scope

Personal configuration for Fish, Neovim, tmux, Ghostty, Herdr, OpenCode, and
Antigravity. These instructions apply to the whole repository.

**This repository is public.** Never put internal, work-project, or
domain-specific names, PR/issue numbers, URLs, or examples in new docs, skills,
or examples.

When working in this dotfiles repository, reading `~/.config` (or
`$XDG_CONFIG_HOME`) is authorized to inspect linked or adjacent tool
configuration. Keep edits inside this checkout unless explicitly asked.

Do not run setup scripts, create symlinks in the normal home directory, install
system packages, or update normal tool installations as part of routine
verification unless explicitly asked.

Key entry points:

- `flake.nix`, `home.nix`, and `desktop.nix` define Home Manager outputs,
  packages, and links.
- `ubuntu_setup.sh` provisions x86_64 Ubuntu and performs privileged changes.
- `Makefile`, `.github/workflows/ci.yml`, and `.github/workflows/nix.yml` define checks and CI.
- `ai/` holds shared rules and skills for OpenCode (`opencode/`) and
  Antigravity (`antigravity/`).
- `fish/README.md` and `nvim/README.md` document shell and editor config.

## Editing Conventions

- Use the main checkout directly on `main`; use session-owned worktrees for
  other branches.
- Proactively commit verified, logically cohesive slices directly to `main`
  without waiting for review, except proactive preference updates under `ai/`
  (leave those uncommitted for review).
- Prefer the smallest change that preserves existing style and behavior.
- Keep static tool config in its own top-level directory and link it through
  Home Manager rather than embedding it in `home.nix`.
- Keep generated state out of Git.
- Update user documentation when behavior or workflows change.
- Use ASCII unless the surrounding file already requires another character set.
- Keep shared shell and terminal config portable across Linux and macOS.

## Neovim

Neovim is installed via `home.nix` (pinned nixpkgs). Config starts in
`nvim/init.lua` and loads grouped plugin specs from `nvim/lua/plugins/` with
revisions locked in `nvim/lazy-lock.json`.

Mason owns LSP selection and versions (`mason-lspconfig` enables installed
servers automatically); server overrides live in `nvim/after/lsp/<name>.lua`. Use
Neovim's native `vim.lsp.config` / `vim.lsp.enable` model, not legacy
`require('lspconfig').SERVER.setup(...)`.

Formatting is configured in `nvim/lua/plugins/formatting.lua` (`conform.nvim`)
and `vim.g.autoformat` in `nvim/lua/options.lua`. Follow `nvim/.stylua.toml`
for Lua formatting (`stylua --check nvim`).

## Verification

Run repository checks from the repo root:

```sh
make check         # ruff, ty, shellcheck, fish --no-execute, pytest, ubuntu_setup_test.sh, node --test
stylua --check nvim
nix build --no-link .#homeConfigurations.<name>.activationPackage
```

Home Manager targets are `mac`, `ubuntu-server`, `ubuntu-desktop`, and `work`.
`tests/ubuntu_setup_test.sh` includes offline Home Manager evaluation and
account-alignment checks when Nix and pinned inputs are available.
`fish/tests/` covers Fish startup ordering, prompt/expansions, `tempstack`,
`__select_branch`, and `ocprofile`. `opencode/plugins/spend/README.md` covers
the spend sidebar tests. Report commands that were not run or were blocked; do
not claim unexecuted checks passed.
