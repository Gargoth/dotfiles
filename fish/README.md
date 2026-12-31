# Fish Guide

User config for interactive Fish shells on Linux and macOS.

## Layout

- `config.fish`: enables vi keybindings (`fish_vi_key_bindings`).
- `conf.d/00-nix.fish`: loads Nix daemon env (if needed) and prepends local and
  Nix profile bins with `fish_add_path --move` (no PATH duplicates in nested
  shells; note this also moves Nix profile bins ahead of `nix shell` /
  `nix develop` entries).
- `conf.d/integrations.fish`: activates `mise` and `atuin` when installed.
- `conf.d/abbreviations.fish`: `eza` (`--color=auto`), `git`, `tmux`, `herdr`,
  and optional `multipass` abbreviations (including `gd1` and
  `preparebranchreview`).
- `conf.d/fish_prompt.fish` + `functions/fish_prompt.fish`: compact async Git
  prompt with exit status, command duration, and virtualenv display; cleans up
  its per-PID universal variable on exit.
- `conf.d/text_expansions.fish`: binds `...` -> `../..`, `!!` -> last command,
  and `!$` -> last argument in vi insert mode.
- `conf.d/ghostty_theme.fish`: reads Ghostty's `theme-current` (`gruvbox` /
  `catppuccin`) on interactive startup to export `$current_theme` (read by
  Neovim); it never writes `theme-current`.
- `completions/`: lazy completion loaders for tools not covered by Nix vendor
  completions (`docker`, `kubectl`, `orbctl`, `dagger`, `fx`, `herdr`, `lxc`,
  `podman`, `temporal`), plus `ocprofile`.

## Key Custom Commands

| Command | Requirements and behavior |
| --- | --- |
| `caffeinate [args]` | Prevents sleep until `Ctrl+C`. macOS forwards args to `/usr/bin/caffeinate` (default `-dims`). Linux uses `systemd-inhibit` for the lid switch and, on GNOME, turns the display off via `org.gnome.Mutter.DisplayConfig` while closed. |
| `cleangitbranch` | Needs `gum`. Force-deletes (`git branch -D`) selected local branches not checked out in any worktree, including unmerged branches, with no extra confirmation after selection. |
| `config [path]` | `cd` into `~/repos/dotfiles/[path]`. |
| `gac` / `gaca` / `gca [msg]` | Stage+commit, stage+amend, or amend with optional unquoted message. |
| `gch` | Needs `gum`. Switches to (or creates a tracking branch for) a remote branch. |
| `gsw [query]` | Needs `gum`. Switches to a local branch. |
| `gdpr [base-ref]` | Show `git diff <base-ref> HEAD` (default `origin/HEAD` or `origin/main`). |
| `gh-starred` | List starred GitHub repos via `gh api`. |
| `git_stats [rev...]` | Print commit dates, shortstats, and subjects (default `--all`). |
| `gri [N]` | Interactive rebase with `--update-refs` on `HEAD~N` (default `1`). |
| `hd` | Needs `herdr`. Opens or focuses a Herdr workspace in the current directory. |
| `mp-mount <instance> <path>` | Needs Multipass, SSHFS, and an RSA/Ed25519 key. Mounts the guest root at `<path>`. |
| `ocprofile [name]` | Switches the active OpenCode profile symlink in `~/.config/opencode/opencode.json` (uses `gum` when omitted). |
| `prepareprreview` | Resolves `origin/HEAD` (fallback `origin/main`) and calls `temp <base-ref>`. |
| `repos [dir]` | `cd` into `~/repos/[dir]`. |
| `temp [count \| ref]` | Creates disposable branch `temp` (recording the return branch in `branch.temp.dotfiles-return-to`) and mixed-resets to `HEAD~count` (default `1`) or `<ref>`. Requires clean tree, named branch, and no existing `temp`. |
| `tempstack` | Finds the nearest older local branch tip on first-parent history and calls `temp <count>`. |
| `cleantemp` | Returns from `temp` to its recorded branch and deletes `temp`; discards tracked changes and untracked files without prompting (prompts via `gum confirm` only when `temp` has unique commits). |

## Tests

Run `make fish-check` for syntax checks and `make test` for pytest coverage in
`fish/tests/` (`test_startup.py`, `test_prompt_and_expansions.py`,
`test_tempstack.py`, `test_select_branch.py`, and `test_ocprofile.py`).
