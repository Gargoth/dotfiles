#!/bin/sh
# Cycle through top-level Herdr spaces, skipping linked Git worktrees.
set -eu

case "${1:-}" in
  --prev) direction="prev" ;;
  --next) direction="next" ;;
  *)
    printf 'usage: %s --prev|--next\n' "$0" >&2
    exit 2
    ;;
esac

if [ "$#" -ne 1 ]; then
  printf 'usage: %s --prev|--next\n' "$0" >&2
  exit 2
fi

herdr_bin="${HERDR_BIN_PATH:-herdr}"
active_id="${HERDR_ACTIVE_WORKSPACE_ID:-}"

target="$(
  "$herdr_bin" workspace list | jq -r --arg dir "$direction" --arg active "$active_id" '
    (.result.workspaces // []) as $ws
    | [ $ws[] | select((.worktree.is_linked_worktree // false) == false) ] as $top
    | ($top | length) as $n
    | if $n == 0 then empty
      else
        (if $active != "" then
          ($ws | map(select(.workspace_id == $active)) | first)
        else
          ($ws | map(select(.focused == true)) | first)
        end) as $cur
        | if $cur == null then empty
          elif $n == 1 then
            if ($cur.worktree.is_linked_worktree // false) then $top[0].workspace_id else empty end
          else
            (if ($cur.worktree.is_linked_worktree // false) then
              ($ws | map(.workspace_id == $cur.workspace_id) | index(true)) as $pos
              | ($ws[0:$pos] | map(select((.worktree.is_linked_worktree // false) == false)) | last) as $parent
              | if $parent != null then
                  ($top | map(.workspace_id == $parent.workspace_id) | index(true))
                else null end
            else
              ($top | map(.workspace_id == $cur.workspace_id) | index(true))
            end) as $idx
            | if $idx == null then
                (if $dir == "prev" then $top[$n - 1].workspace_id else $top[0].workspace_id end)
              else
                (if $dir == "prev" then -1 else 1 end) as $step
                | $top[(($idx + $step + $n) % $n)].workspace_id
              end
          end
      end
  '
)"

if [ -n "$target" ] && [ "$target" != "$active_id" ]; then
  "$herdr_bin" workspace focus "$target" >/dev/null
fi
