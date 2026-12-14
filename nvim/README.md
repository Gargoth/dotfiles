# Neovim Configuration

See [`docs/keybindings.md`](docs/keybindings.md) and [`docs/workflows.md`](docs/workflows.md) for mappings and workflows (including the Gitsigns review flow and Fish review helpers).

## Requirements

- Neovim (daily editor via Home Manager; verification version pinned in [`mise.toml`](mise.toml))
- [mise](https://mise.jdx.dev/) for pinned verification tools
- Python 3.9+, Git, C/C++ compilers, Node.js/npm, and Cargo (for checks and plugin/tool builds)
- Java (optional, only for Kotlin formatting)

## Pins, LSPs, and formatters

- **Plugins:** Pinned in [`lazy-lock.json`](lazy-lock.json); restore in your normal install with `:Lazy restore`.
- **Standalone tools and formatters:** Pinned in [`lua/tools/packages.lua`](lua/tools/packages.lua) (aliases in [`lua/tools/formatters.lua`](lua/tools/formatters.lua)); install in your normal install with `:MasonToolsInstallSync`. Main formatters also install on first use when opening a matching filetype (pipelines install every tool; alternatives install the first choice; see [`lua/plugins/conform-nvim.lua`](lua/plugins/conform-nvim.lua)). Opening a file does not auto-format it; toggle format-on-save with `<leader>uf`.
- **Language servers (LSPs):** Managed manually via `:Mason` (not pinned or auto-installed on file open). Installed servers mapped by `mason-lspconfig` enable automatically with overrides from `after/lsp/`; uninstalling disables them until reinstalled. `ruff` and `stylua` are mapped as both formatters and LSPs, so installing them enables their LSPs too.
- **Treesitter:** `tree-sitter-cli` is a pinned standalone tool (not an LSP). Parser revisions come from `tree-sitter-manager.nvim` ([`lua/plugins/tree-sitter-manager.lua`](lua/plugins/tree-sitter-manager.lua)); install extra parsers with `:TSInstallSync`.
- **Pin limits:** Only direct pins are locked; Mason's registry and npm/pip/Cargo transitive dependencies are not, so reinstalls are not byte-for-byte identical.

## Verify and maintain

Run from `nvim/` (with mise shell activation enabled, `mise exec --` is optional):

```sh
mise trust
mise install                   # Install pinned Neovim, Task, and StyLua
mise exec -- task setup        # Restore locked plugins and pinned standalone tools (not LSPs)
mise exec -- task test:install # Fresh-install and Mason LSP lifecycle tests (needs network)
mise exec -- task check        # Syntax, formatting, startup, pins, and live Python LSP check
mise exec -- task doctor       # Tool versions and LSP health
```

- **Isolation and locking:** Tasks run in isolated XDG directories under `.task/` without touching your normal Neovim install. Run tasks one at a time (they share an exclusive lock and kill the Neovim process group on timeout).
- **Order and failures:** Run `task setup` first, and run `task test:install` once before the first `task check`. Checks fail (nonzero exit) on missing or drifted dependencies instead of skipping or auto-restoring them.
- **Sandbox reset scope:** `task test:install` resets only the sandbox's Python tools (`ty`, Black, and Ruff), needs network access, and tests formatter first-use install, outage retry, and `ty` install/uninstall/reinstall. `task check:full` runs both fast and fresh-install checks. Live attachment of other LSPs is not tested.
- **Doctor warnings:** `task doctor` prints upstream filetype warnings as info; not all are failures.

## Upgrade pins

1. Update Neovim in the flake's nixpkgs, then match the exact version in [`mise.toml`](mise.toml) and [`tests/config_spec.lua`](tests/config_spec.lua).
2. Update Blink's `version` in [`lua/plugins/blink-cmp.lua`](lua/plugins/blink-cmp.lua), then run `:Lazy update` and review and commit [`lazy-lock.json`](lazy-lock.json), including Blink's matching commit.
3. Update standalone tool pins in [`lua/tools/packages.lua`](lua/tools/packages.lua); manage LSP versions in `:Mason`.
4. Run `task setup`, `task test:install`, `task check`, and `task doctor`, and review the diff.
