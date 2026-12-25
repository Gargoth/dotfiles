const WEEKDAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const money = new Intl.NumberFormat("en-US", { style: "currency", currency: "USD" })

function pad(value) {
  return String(value).padStart(2, "0")
}

function formatReset(kind, resetsAt) {
  const date = new Date(resetsAt)
  if (Number.isNaN(date.getTime())) return undefined
  const time = `${pad(date.getHours())}:${pad(date.getMinutes())}`
  if (kind === "rolling") return time
  if (kind === "weekly") return `${WEEKDAYS[date.getDay()]} ${time}`
  return `${MONTHS[date.getMonth()]} ${date.getDate()}`
}

export function goMeterLines(go) {
  if (!go) return []
  const meters = [
    ["Rolling", "rolling", go.rolling],
    ["Weekly", "weekly", go.weekly],
    ["Monthly", "monthly", go.monthly],
  ]
  return meters.map(([label, kind, meter]) => {
    if (!meter || !Number.isFinite(meter.percent)) return `${label}: unavailable`
    const details = []
    if (meter.limited) details.push("limited")
    const reset = formatReset(kind, meter.resetsAt)
    if (reset) details.push(`resets ${reset}`)
    const suffix = details.length ? ` (${details.join(", ")})` : ""
    return `${label}: ${meter.percent}%${suffix}`
  })
}

export function formatMoney(value) {
  return value === undefined ? "unavailable" : money.format(value)
}

function formatPct(value) {
  if (value === undefined) return "n/a"
  if (value === 0) return "0%"
  if (value > 0 && value < 1) return "<1%"
  return `~${Math.round(value)}%`
}

function formatTokens(value) {
  if (value >= 1_000_000) return `${(value / 1_000_000).toFixed(1).replace(/\.0$/, "")}M tok`
  if (value >= 1000) return `${Math.round(value / 1000)}k tok`
  return `${value} tok`
}

function planLabel(plan) {
  if (plan === "go-plus") return "Go Plus"
  if (plan === "go-teams") return "Go Teams"
  return "Go"
}

function fallbackLine(summary) {
  return `${summary.steps} Go messages, ${formatTokens(summary.uncachedTokens)}`
}

function extraLines(summary) {
  const amount = formatMoney(summary.nonGoCost)
  if (amount !== "$0.00") return [`Non-Go: ${amount}`]
  return []
}

function sessionSection(state) {
  const plan = planLabel(state.goPlan)
  if (state.summary === undefined) {
    return { heading: `Session Go (loading, ${plan})`, gapBefore: true, lines: [] }
  }
  if (state.summary === null) {
    return { heading: `Session Go (unavailable, ${plan})`, gapBefore: true, lines: [] }
  }
  const summary = state.summary
  if (!summary.catalogAvailable) {
    return {
      heading: `Session Go (catalog unavailable, ${plan})`,
      gapBefore: true,
      lines: [fallbackLine(summary), ...extraLines(summary)],
    }
  }
  const details = [`${plan} estimate`]
  if (state.peakFactor > 1) details.push(`${state.peakFactor}x now`)
  if (summary.unmappedModels.length > 0) details.push("partial")
  return {
    heading: `Session Go (${details.join(", ")})`,
    gapBefore: true,
    lines: [
      `Rolling: ${formatPct(summary.rollingPct)}`,
      `Weekly: ${formatPct(summary.weeklyPct)}`,
      `Monthly: ${formatPct(summary.cyclePct)}`,
      ...extraLines(summary),
    ],
  }
}

export function spendSections(state) {
  if (!state.goMode) {
    const lines = [`Today: ${formatMoney(state.local.today)}`]
    if (
      state.local.sessionToday !== undefined &&
      formatMoney(state.local.sessionToday) !== formatMoney(state.local.today)
    ) {
      lines.push(`Session today: ${formatMoney(state.local.sessionToday)}`)
    }
    lines.push(`Month: ${formatMoney(state.local.month)}`)
    return [{ heading: "Spend", gapBefore: false, lines }]
  }

  const usage = state.goUsage
  let heading = "Go usage"
  if (usage === undefined) heading = "Go usage loading"
  if (usage === null) heading = "Go usage unavailable"
  const usageSection = { heading, gapBefore: false, lines: goMeterLines(usage ?? null) }
  if (!usage) return [usageSection]
  return [usageSection, sessionSection(state)]
}
