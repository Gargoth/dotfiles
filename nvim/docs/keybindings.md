# Neovim Keybindings

The leader and local leader are defined in [`lua/globals.lua`](../lua/globals.lua).
Press the leader and pause to explore available mappings with Which-key. General
mappings live in [`lua/keymaps.lua`](../lua/keymaps.lua); plugin and LSP mappings
live in [`lua/plugins/`](../lua/plugins/). Use `:map`, `:imap`, or `:tmap` to
list current mappings, including non-leader keys. See the
[workflow guide](workflows.md) for practical recipes and the keys they use.

Some mappings are buffer-local and require an attached plugin, LSP client, or Git
repository. Plugin pickers and explorers have local mappings that can override
general navigation while open. Use `:verbose nmap <key>`, `:verbose imap <key>`,
or `:verbose tmap <key>` to find the mapping that wins in the current context.

## Picker and Git safety

In generic Snacks pickers, `Ctrl+Q` exports selected entries, or all results
when nothing is selected, to quickfix. `Enter` opens an entry; `Ctrl+V`, `Ctrl+S`,
and `Ctrl+T` use alternate split, horizontal split, and tab actions where the
picker provides them. In Git pickers, `Tab` stages or unstages and `Ctrl+R`
restores; they are not harmless selection keys.

Snacks buffer-delete actions can close all or other buffers; review their effects
before using them.

Gitsigns gutter signs mark additions, changes, and deletions. The
[review workflows](workflows.md#review-a-prepared-git-diff) explain hunk
navigation, comparison bases, and the precautions for staging or resetting.
The Fish review helpers and their reset/cleanup behavior are documented in
[`fish/README.md`](../../fish/README.md).

## Completion and terminal

Blink completion uses the preset in [`lua/plugins/blink-cmp.lua`](../lua/plugins/blink-cmp.lua);
see `:help blink-cmp-config-keymap` for its mappings. In particular, `Ctrl+Y`
accepts a completion; Enter is not the configured acceptance key.

`:terminal` opens a native terminal. Press `Ctrl-\ Ctrl-N` to leave terminal
input mode. There is no project-wide terminal toggle mapping.
