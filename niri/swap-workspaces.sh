#!/bin/sh
# Swap the active workspaces of the two connected monitors.
set -eu

tab=$(printf '\t')

# Move a workspace to a monitor index when it isn't already there.
reorder_workspace() {
    idx=$(niri msg --json workspaces | jq -r --argjson id "$1" --arg out "$2" '
        [.[] | select(.id == $id and .output == $out)]
        | if length == 1 then .[0].idx | tostring else empty end
    ')
    if [ -n "$idx" ] && [ "$idx" != "$3" ]; then
        # Index references resolve on the active monitor.
        niri msg action focus-monitor "$2"
        niri msg action move-workspace-to-index --reference "$idx" "$3"
    fi
}

# Active workspaces on live outputs, with the focused one first:
# output, id, idx, empty (1 when the workspace has no name or windows).
workspaces=$(niri msg --json workspaces)
active=$(printf '%s\n' "$workspaces" | jq -r '
    [.[] | select(.output != null and .is_active)]
    | if length != 2 or (map(select(.is_focused)) | length) != 1 then empty
      else sort_by(if .is_focused then 0 else 1 end)[]
      | [
          .output,
          (.id | tostring),
          (.idx | tostring),
          (if .active_window_id == null and .name == null then "1" else "0" end)
        ]
      | @tsv
      end
')

if [ -z "$active" ]; then
    exit 0
fi

IFS="$tab" read -r out_a ws_a_id idx_a ws_a_empty <<EOF
$(printf '%s\n' "$active" | sed -n 1p)
EOF
IFS="$tab" read -r out_b ws_b_id idx_b ws_b_empty <<EOF
$(printf '%s\n' "$active" | sed -n 2p)
EOF

# Swapping two empty unnamed workspaces would only flicker and risk deleting one.
if [ "$ws_a_empty" = 1 ] && [ "$ws_b_empty" = 1 ]; then
    exit 0
fi

# A is focused, so its active workspace becomes active on B after this move.
niri msg action move-workspace-to-monitor "$out_b"
reorder_workspace "$ws_a_id" "$out_b" "$idx_b"

workspaces=$(niri msg --json workspaces)
ws_b_idx=$(printf '%s\n' "$workspaces" | jq -r --argjson id "$ws_b_id" --arg out "$out_b" '
    [.[] | select(.id == $id and .output == $out)]
    | if length == 1 then .[0].idx | tostring else empty end
')
if [ -z "$ws_b_idx" ]; then
    # An empty unnamed B workspace can be pruned during move 1; A then only
    # needs its fallback workspace focused, which the code below handles.
    if [ "$ws_b_empty" != 1 ]; then
        niri msg action focus-monitor "$out_a"
        exit 1
    fi
else
    # Move B's original workspace without unfocusing A's workspace on B.
    niri msg action move-workspace-to-monitor --reference "$ws_b_idx" "$out_a"
    reorder_workspace "$ws_b_id" "$out_a" "$idx_a"
fi

# Empty unnamed workspaces are pruned on insertion, so fall back to A's last workspace.
workspaces=$(niri msg --json workspaces)
target=$(printf '%s\n' "$workspaces" | jq -r --argjson id "$ws_b_id" --arg out "$out_a" '
    [.[] | select(.output == $out)] as $on_a
    | ($on_a | map(select(.id == $id))) as $moved
    | (if ($moved | length) == 1 then $moved[0]
       elif ($on_a | length) > 0 then ($on_a | max_by(.idx))
       else null end)
    | if . == null then empty
      else [(.idx | tostring), (if .is_active then "1" else "0" end)] | @tsv
      end
')
if [ -z "$target" ]; then
    niri msg action focus-monitor "$out_a"
    exit 1
fi
IFS="$tab" read -r target_idx target_active <<EOF
$target
EOF

niri msg action focus-monitor "$out_a"
if [ "$target_active" != 1 ]; then
    niri msg action focus-workspace "$target_idx"
fi
