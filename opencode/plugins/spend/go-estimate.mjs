function tokenCount(value) {
  return typeof value === "number" && Number.isFinite(value) && value > 0 ? value : 0
}

function parseClock(value) {
  if (typeof value !== "string") return undefined
  const match = /^(\d{2}):(\d{2})$/.exec(value)
  if (!match) return undefined
  const hours = Number(match[1])
  const minutes = Number(match[2])
  if (hours > 23 || minutes > 59) return undefined
  return hours * 60 + minutes
}

function matchesTimeCondition(when, date) {
  if (!when || typeof when !== "object") return false
  for (const key of Object.keys(when)) {
    if (key === "utc_days") {
      const days = when.utc_days?.in
      if (!Array.isArray(days)) return false
      const day = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"][date.getUTCDay()]
      if (!days.includes(day)) return false
      continue
    }
    if (key === "utc_hours") {
      const current = date.getUTCHours() * 60 + date.getUTCMinutes()
      const bounds = when.utc_hours
      if (!bounds || typeof bounds !== "object") return false
      for (const [operator, raw] of Object.entries(bounds)) {
        const target = parseClock(raw)
        if (target === undefined) return false
        if (operator === "gte" && !(current >= target)) return false
        if (operator === "gt" && !(current > target)) return false
        if (operator === "lte" && !(current <= target)) return false
        if (operator === "lt" && !(current < target)) return false
        if (!["gte", "gt", "lte", "lt"].includes(operator)) return false
      }
      continue
    }
    if (key === "any") {
      if (!Array.isArray(when.any) || !when.any.some((item) => matchesTimeCondition(item, date))) return false
      continue
    }
    if (key === "all") {
      if (!Array.isArray(when.all) || !when.all.every((item) => matchesTimeCondition(item, date))) return false
      continue
    }
    return false
  }
  return true
}

export function matchMultiplier(multipliers, timestampMs) {
  if (!Array.isArray(multipliers) || multipliers.length === 0) return 1
  const date = new Date(timestampMs)
  if (Number.isNaN(date.getTime())) return 1
  let factor = 1
  for (const rule of multipliers) {
    if (!rule || typeof rule.factor !== "number") continue
    if (matchesTimeCondition(rule.when, date)) factor *= rule.factor
  }
  return factor
}

function matchesContextCondition(when, contextTokens) {
  if (!when) return true
  const context = when.context
  if (!context || typeof context !== "object") return false
  for (const [operator, raw] of Object.entries(context)) {
    if (typeof raw !== "number") return false
    if (operator === "gt" && !(contextTokens > raw)) return false
    if (operator === "gte" && !(contextTokens >= raw)) return false
    if (operator === "lt" && !(contextTokens < raw)) return false
    if (operator === "lte" && !(contextTokens <= raw)) return false
    if (!["gt", "gte", "lt", "lte"].includes(operator)) return false
  }
  return true
}

function selectOverride(rules, contextTokens) {
  if (!Array.isArray(rules)) return undefined
  return rules.find((rule) => matchesContextCondition(rule?.when, contextTokens))
}

function cacheWritePrice(write) {
  if (typeof write === "number" && Number.isFinite(write)) return write
  if (!write || typeof write !== "object") return 0
  const values = Object.values(write).filter((value) => typeof value === "number" && Number.isFinite(value))
  return values.length ? Math.min(...values) : 0
}

function numberOr(value, fallback) {
  return typeof value === "number" && Number.isFinite(value) ? value : fallback
}

export function estimateGoMessage(msg, model, plan) {
  const text = model?.cost?.text
  if (!text?.input || !text?.output || !msg?.tokens) return undefined
  const tokens = msg.tokens
  const input = tokenCount(tokens.input)
  const output = tokenCount(tokens.output)
  const reasoning = tokenCount(tokens.reasoning)
  const cacheRead = tokenCount(tokens.cache?.read)
  const cacheWrite = tokenCount(tokens.cache?.write)
  const context = input + cacheRead + cacheWrite

  const inputOverride = selectOverride(text.input.overrides, context)
  const outputOverride = selectOverride(text.output.overrides, context)
  const inputPrice = numberOr(inputOverride?.price, text.input.price)
  const cacheReadPrice = numberOr(inputOverride?.cache?.read, numberOr(text.input.cache?.read, 0))
  const writeRaw = inputOverride?.cache?.write ?? text.input.cache?.write
  const writePrice = cacheWritePrice(writeRaw)
  const outputPrice = numberOr(outputOverride?.price, text.output.price)

  const baseCost =
    (input * inputPrice +
      cacheRead * cacheReadPrice +
      cacheWrite * writePrice +
      (output + reasoning) * outputPrice) /
    1_000_000
  const monthlyUsage = model.go?.monthly_usage
  if (monthlyUsage === null) return { pctOfMonthly: 0, mapped: true }
  const monthlyLimit = monthlyUsage?.[plan]
  if (typeof monthlyLimit !== "number" || monthlyLimit <= 0) return { pctOfMonthly: undefined, mapped: false }
  const multiplier = matchMultiplier(model.cost?.multipliers, msg.time?.created)
  return { pctOfMonthly: (baseCost * multiplier * 100) / monthlyLimit, mapped: true }
}

function within(range, timestamp) {
  return timestamp >= range.from && timestamp < range.to
}

export function summarizeGoMessages(messages, ranges, catalog, plan) {
  const catalogAvailable = Boolean(catalog)
  let rollingPct = 0
  let weeklyPct = 0
  let cyclePct = 0
  let steps = 0
  let uncachedTokens = 0
  let nonGoCost = 0
  const unmapped = new Set()

  for (const msg of messages) {
    const created = msg?.time?.created
    if (typeof created !== "number" || !within(ranges.cycle, created)) continue
    const providerID = msg.model?.providerID
    if (providerID !== "opencode-go") {
      nonGoCost += typeof msg.cost === "number" ? msg.cost : 0
      continue
    }

    steps += 1
    const tokens = msg.tokens
    if (tokens) {
      const input = tokenCount(tokens.input)
      const output = tokenCount(tokens.output)
      const reasoning = tokenCount(tokens.reasoning)
      const cacheWrite = tokenCount(tokens.cache?.write)
      uncachedTokens += input + output + reasoning + cacheWrite
    }

    if (!catalog) continue
    const modelID = msg.model?.id
    const model = modelID ? catalog.get(modelID) : undefined
    if (!model) {
      unmapped.add(modelID ?? "unknown")
      continue
    }
    if (!tokens) continue
    const estimate = estimateGoMessage(msg, model, plan)
    if (!estimate?.mapped) {
      unmapped.add(modelID)
      continue
    }
    cyclePct += estimate.pctOfMonthly
    if (within(ranges.weekly, created)) weeklyPct += estimate.pctOfMonthly * 2
    if (within(ranges.rolling, created)) rollingPct += estimate.pctOfMonthly * 5
  }

  return {
    catalogAvailable,
    rollingPct: catalogAvailable ? rollingPct : undefined,
    weeklyPct: catalogAvailable ? weeklyPct : undefined,
    cyclePct: catalogAvailable ? cyclePct : undefined,
    steps,
    uncachedTokens,
    nonGoCost,
    unmappedModels: [...unmapped],
  }
}
