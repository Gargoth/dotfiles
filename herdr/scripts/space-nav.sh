#!/bin/sh
# Cycle through top-level Herdr spaces, skipping linked Git worktrees.
set -eu

case "$#:${1:-}" in
  1:--prev) direction="prev" ;;
  1:--next) direction="next" ;;
  *)
    printf 'usage: %s --prev|--next\n' "$0" >&2
    exit 2
    ;;
esac

herdr_bin="${HERDR_BIN_PATH:-herdr}"
active_id="${HERDR_ACTIVE_WORKSPACE_ID:-}"

target="$(
  "$herdr_bin" workspace list | jq -r --arg dir "$direction" --arg active "$active_id" '
    def is_wt: .worktree.is_linked_worktree // false;
    def idx_of($list; $id): $list | map(.workspace_id == $id) | index(true);
    (.result.workspaces // []) as $ws
    | [ $ws[] | select(is_wt | not) ] as $top
    | ($top | length) as $n
    | if $n == 0 then empty
      else
        (if $active != "" then
          ($ws | map(select(.workspace_id == $active)) | first)
        else
          ($ws | map(select(.focused == true)) | first)
        end) as $cur
        | if $cur == null then empty
          else
            (if ($cur | is_wt) then
              idx_of($ws; $cur.workspace_id) as $pos
              | ($ws[0:$pos] | map(select(is_wt | not)) | last) as $parent
              | if $parent != null then idx_of($top; $parent.workspace_id) else null end
            else
              idx_of($top; $cur.workspace_id)
            end) as $idx
            | (if $idx == null then
                (if $dir == "prev" then $top[$n - 1].workspace_id else $top[0].workspace_id end)
              else
                $top[($idx + (if $dir == "prev" then -1 else 1 end) + $n) % $n].workspace_id
              end)
            | select(. != $cur.workspace_id)
          end
      end
  '
)"

if [ -n "$target" ]; then
  "$herdr_bin" workspace focus "$target" >/dev/null
fi
