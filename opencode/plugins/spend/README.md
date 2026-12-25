# Spend sidebar plugin

Adds spending information to the OpenCode sidebar.

## What the sidebar shows

Non-Go profiles keep the dollar view: `Today`, `Session today` when it differs
from today, and `Month` from local session costs and statistics.

Go profiles (`providerID: "opencode-go"`) show:

```text
Go usage
Rolling: 68% (resets 19:03)
Weekly: 32% (resets Mon 13:00)
Monthly: 80% (resets Jan 7)

Session Go (Go estimate, 2x now)
Rolling: ~24%
Weekly: ~9%
Monthly: ~5%
Non-Go: $0.60
```

- **Go usage** reports the exact account-wide meters and reset times from
  `experimental.usage.limits()`.
- **Session Go** estimates this session and its subagents over the rolling,
  weekly, and billing-cycle windows. Values are marked `~` because OpenCode does
  not expose per-request Go allowance locally. The `2x now` suffix appears when
  the selected Go model is currently in an active peak multiplier window.
- **Non-Go** is the exact local cost of paid subagents from other providers
  during the current billing cycle and is hidden when it formats as `$0.00`.
- If the catalog cannot be fetched or times out, the sidebar shows the exact Go
  message count and non-cache-read token count instead of estimates.
- A blank line separates **Go usage** from **Session Go**.

## Configuration

Set the subscription tier in `opencode/cli.json` using the spend plugin's
`options.goPlan`. Accepted values are `go`, `go-plus`, and `go-teams`; invalid
values fall back to `go`.

```json
{
  "plugins": [
    {
      "package": "./plugins/spend",
      "options": {
        "goPlan": "go"
      }
    }
  ]
}
```

Keep `goPlan` in sync with the real subscription. The plan name appears in the
sidebar heading so drift is visible.

## How the estimate works

`go-estimate.mjs` prices each Go assistant message from the public catalog at
`https://opencode.ai/inference/go/v1/models`:

- input, output, reasoning, cache reads, and cheapest cache-write tier;
- long-context price overrides based on input + cache tokens;
- time-of-day multipliers such as the DeepSeek weekday peak;
- each model's `go.monthly_usage[plan]` quota weight.

The rolling window is 20% of the monthly allowance, the weekly window is 50%,
and the billing cycle is 100%. Window ranges come from the `resetsAt` values in
`experimental.usage.limits()`. Free models with `monthly_usage: null` count as
zero quota; unknown models mark the estimate `partial`.

## Tests

Run all spend plugin tests offline:

```sh
node --test opencode/plugins/spend/*.test.mjs
```

No network or running OpenCode service is required. Tests use Node's built-in
test runner and the committed catalog fixture.

| Test file | Covers |
| --- | --- |
| `costs.test.mjs` | Local calendar/day ranges, Go window ranges, subagent pagination, message range filtering and deduplication. |
| `go-catalog.test.mjs` | Catalog fixture indexing, invalid entries, malformed responses, TTL caching, retry throttling, stale fallback and fetch timeout abort. |
| `go-estimate.test.mjs` | Peak multiplier boundaries, pricing overrides, cache-write tiers, free/unknown models, window bucketing, non-Go separation and session-family scans. |
| `format.test.mjs` | Meter reset labels, exact sidebar strings, blank-line gap metadata, loading/unavailable/fallback states and the non-Go view. |
| `state.test.mjs` | Go and local refresh lifecycles, last-good Go usage retention, malformed usage handling, agent/session switches, stale summary clearing on reset changes, delayed follow-up refresh, polling and cleanup. |

## Offline catalog fixture

`fixtures/go-models.json` is a snapshot of the public Go catalog. Refresh it
when Go models or prices change, then rerun the tests:

```sh
curl -fsSL --max-time 30 https://opencode.ai/inference/go/v1/models \
  -o opencode/plugins/spend/fixtures/go-models.json
node --test opencode/plugins/spend/*.test.mjs
```

Optional TSX syntax check with Bun:

```sh
tmp=$(mktemp -d)
cat > "$tmp/tsconfig.json" <<'EOF'
{
  "compilerOptions": {
    "jsx": "react-jsx",
    "jsxImportSource": "solid-js"
  }
}
EOF
bun build opencode/plugins/spend/tui.tsx \
  --tsconfig-override "$tmp/tsconfig.json" \
  --external @opencode/plugin/tui --external 'solid-js*' \
  --outdir "$tmp/out" --target=browser
```

The tests verify exact strings and `gapBefore` layout metadata, but not rendered
TUI glyphs. Check the live sidebar once after changing `tui.tsx`.

## Known limits

- Session estimates cannot attribute requests made from other devices; account
  meters include all devices and clients.
- Non-Go cost and fallback activity counts cover the current billing cycle, so
  activity from earlier cycles in the same session is not shown.
- The usage endpoint reports rounded integer percentages, so account meters and
  session estimates can differ slightly.
- Catalog or schema changes can break estimates; the fallback keeps exact
  activity counts visible.
- An unknown `goPlan` or model can make estimates partial or inaccurate.
- `opencode-go` messages record `$0` local cost, so dollar totals only reflect
  paid providers.
