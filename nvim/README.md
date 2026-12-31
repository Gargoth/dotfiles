# Neovim Guide

Neovim is installed via [`../home.nix`](../home.nix) from the pinned nixpkgs
input. Configuration starts in [`init.lua`](init.lua) and loads plugins via
`lazy.nvim` (revisions locked in [`lazy-lock.json`](lazy-lock.json)).

## Structure

- `init.lua`: bootstraps `lazy.nvim`, loads core modules, and applies the
  colorscheme from `$current_theme` (`catppuccin` default or `gruvbox`).
- `lua/options.lua`: globals (`mapleader = ' '`, `autoformat = false`) and
  editor options.
- `lua/keymaps.lua`: core navigation, diagnostic, quickfix, LSP command, and UI
  toggle keymaps (including visual `<leader>cr` to copy `path:lines`).
- `lua/autocmds.lua`: native Treesitter start and yank highlight.
- `lua/utils/review.lua`: review-base picker (`<leader>sgd`/`<leader>sgD`) and
  changed-files picker (`<leader>sgc`).
- `lua/plugins/`: grouped plugin specs (`ui`, `snacks`, `lsp`, `completion`,
  `formatting`, `git`, `editing`).
- `after/lsp/`: server overrides (`lua_ls`, `ty`, `vtsls`).

## Workflows

- **LSPs:** Install manually with `:Mason` (`<leader>cm`). `mason-lspconfig`
  automatically enables installed servers via Neovim's native `vim.lsp.enable`
  (installing or uninstalling a server in `:Mason` takes effect after restarting
  Neovim).
- **Formatters:** Configured in `lua/plugins/formatting.lua` (`conform.nvim`).
  Format manually with `<leader>cf`, toggle format-on-save with `<leader>uf`,
  and install pinned formatters on demand with `:MasonToolsInstall`.
- **Treesitter:** Parsers are managed with `:TSManager` (`<leader>ct`).
- **Git review:** `<leader>sgd` picks a review base, pins Gitsigns to it, and
  opens `Snacks.picker.git_diff`; `<leader>sgD` clears the base; `<leader>sgc`
  lists files changed against the default branch.

## Checks

Format and verify Lua formatting from the repository root with:

```sh
stylua --check nvim
```
