# Neovim Workflows

These recipes describe the current configuration. See the [Neovim guide](../README.md)
for Mason LSP selection and sandbox verification. Tool pins live in
[`lua/tools/packages.lua`](../lua/tools/packages.lua), plugin pins in
[`lazy-lock.json`](../lazy-lock.json), and verification tool pins in
[`mise.toml`](../mise.toml).

## Review a Prepared Git Diff

The existing Fish workflow makes a temporary review branch:

```fish
preparebranchreview  # last commit against its parent
prepareprreview      # current branch against local origin default branch
tempstack            # current stack layer above the nearest older local branch
```

Start from a named branch with a clean tree and no existing `temp` branch. The
helper records the return branch and performs a mixed reset on `temp`; your
original branch is not changed. `prepareprreview` does not fetch or inspect a
GitHub pull request. A mixed reset can leave added files untracked, so inspect
both `git status` and `git diff`.

For a read-only comparison, use `gd1` for the latest commit against its parent
or `gdpr [base-ref]` for `HEAD` against the local remote-default branch. These
helpers do not create `temp`, change branches, or include local working-tree
changes. They are useful when you want the same committed comparison without
the cleanup step. For the same review inside Neovim, use the picker described
in [Review Committed Changes Read-Only](#review-committed-changes-read-only).

Inside Neovim:

1. Press `Space sgs` to open Snacks Git status.
2. Use the picker preview to inspect files. Press `Ctrl+Q` to export selected
   entries, or all entries when none are selected, to quickfix.
3. Use `]q` and `[q` to move between changed files.
4. Use the Gitsigns gutter markers as the authoritative visual list of hunks
   in the current file. The markers distinguish additions, changes, and
   deletions relative to the current Git comparison base.
5. Use `]c` and `[c` to move between Gitsigns hunks. Press `Space p` to open
   the previous version of the current hunk and compare what changed.
6. Press `Space q` to toggle quickfix when you need more screen space.

When finished, return to Fish and run `cleantemp`. It discards tracked and
untracked changes without confirmation, and asks before deleting commits unique
to `temp`. Save anything you want to keep first. Do not use it as generic branch
cleanup.

## Review Committed Changes Read-Only

`Space sgd` reviews committed work without touching the checkout, index, or
branch. It opens a review base picker:

1. Pick a commit row or a branch row. Commit rows are labeled `HEAD~N`, where
   `HEAD~0` is `HEAD` and `HEAD~2` is two first-parent commits back; the row
   also lists the branches and tags pointing at that commit. Branches whose
   commits fall outside the list, or that have moved ahead of `HEAD`, appear
   as their own rows, so typing a name such as `main` always finds it.
2. The choice becomes the Gitsigns comparison base for all buffers, and the
   hunk-level diff picker opens immediately.
3. Use `Enter` on a hunk to jump to it, `Ctrl+Q` to send hunks to quickfix, and
   `]q`/`[q` to review them. In each file, the gutter signs, `]c`/`[c`, and
   `Space p` compare against the chosen base instead of the index.
4. Press `Space sgD` or pick `(clear review base)` to restore the normal index
   comparison. Resetting is optional; the base only lives in the current
   Neovim session.

There is no worktree change and no `cleantemp` step. Two limits matter while a
review base is set: visual `Space hs`/`Space hr` still stage or reset hunks even
though the hunk was computed against the review base, so clear the base before
staging or resetting hunks; and Gitsigns compares the worktree to the ref itself
while the picker diffs against its merge base, so a base branch that has moved
ahead can show extra changes in the gutter.

## Search to Quickfix

1. Use `Space sf` for files, `Space sgr` for grep, or `Space sdd` for
   diagnostics.
2. In the picker, use `Ctrl+Q` to export results.
3. Use `]q`/`[q` to traverse results and `Space q` to show or hide the list.

For diagnostics, `Space cq` populates a location list instead. Traverse it with
`]l`/`[l`, or open it with the Trouble `Space xL` mapping.

## LSP Navigation and Refactoring

LSP mappings appear only after a matching server attaches. For example, use
`K` for hover and `Space ca` for code actions. Discover the remaining mappings
with `:map`, Which-key, or [`lua/plugins/lsp.lua`](../lua/plugins/lsp.lua).

If a server is missing, install it with `:Mason` (`Space cm`). Mason enables
installed servers mapped by `mason-lspconfig`, and the matching filetype then
attaches. Opening a file never installs an LSP. Formatting tools install on
first use. Use `:checkhealth vim.lsp` to diagnose LSP problems.

## Format Deliberately

Use `Space cf` for the current buffer or visual selection. Use `Space uf` to
toggle format-on-save for the session, and `:echo g:autoformat` to check its
current state. Its startup value is in [`lua/globals.lua`](../lua/globals.lua).

Conform uses the pipelines and alternatives in
[`lua/plugins/conform-nvim.lua`](../lua/plugins/conform-nvim.lua). The first use
of a filetype may install the formatter; opening a file does not automatically
format it.

## Buffers and Windows

Use `Space Space` to find an open buffer. Harpoon can keep frequently used
files within reach; see its mappings in
[`lua/plugins/harpoon.lua`](../lua/plugins/harpoon.lua). Window navigation and
resizing mappings are in [`lua/keymaps.lua`](../lua/keymaps.lua).

## Search and Replace

`Space S` opens GrugFar. Use its file and pattern fields to scope the operation,
review the preview, and treat replace/sync actions as edits across multiple
files. Save or review the affected buffers before leaving the picker.

## Terminal and Troubleshooting

Use `:terminal` for a native terminal. Press `Ctrl-\ Ctrl-N` to return to Normal
mode. Snacks explorer also offers a contextual terminal action with `Ctrl+T`.

Useful recovery commands include:

```vim
:Lazy
:Mason
:checkhealth vim.lsp
:TSInstallSync <language>
```

Use `:verbose nmap <key>` or the equivalent insert/terminal command to identify
which plugin owns a mapping. Some mappings are buffer-local, plugin-local, or
conditional and will not appear everywhere.
