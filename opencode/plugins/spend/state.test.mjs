import assert from "node:assert/strict"
import { test } from "node:test"
import { cycleRange, dayRange, rollingRange, weeklyRange } from "./costs.mjs"
import { createSpendController, normalizeGoPlan } from "./state.mjs"

const NOW = Date.UTC(2026, 11, 25, 2, 0)

function meterUsage(overrides = {}) {
  return {
    rolling: { percent: 10, limited: false, resetsAt: Date.parse("2026-12-25T19:03:00Z") },
    weekly: { percent: 20, limited: false, resetsAt: Date.parse("2026-12-28T13:00:00Z") },
    monthly: { percent: 30, limited: false, resetsAt: Date.parse("2027-01-07T09:44:00Z") },
    ...overrides,
  }
}

function createScheduler() {
  let nextID = 1
  const timeouts = new Map()
  const intervals = new Map()
  return {
    timeouts,
    intervals,
    setTimeout(fn, ms) {
      const id = nextID++
      timeouts.set(id, { fn, ms })
      return id
    },
    clearTimeout(id) {
      timeouts.delete(id)
    },
    setInterval(fn, ms) {
      const id = nextID++
      intervals.set(id, { fn, ms })
      return id
    },
    clearInterval(id) {
      intervals.delete(id)
    },
    countTimeouts(ms) {
      return [...timeouts.values()].filter((timer) => timer.ms === ms).length
    },
    runTimeout(ms) {
      const entry = [...timeouts].find(([, timer]) => timer.ms === ms)
      assert.ok(entry, `expected a ${ms}ms timeout`)
      timeouts.delete(entry[0])
      entry[1].fn()
    },
    runIntervals() {
      for (const timer of intervals.values()) timer.fn()
    },
  }
}

function createClient(calls, usageFn, statsFn) {
  return {
    experimental: {
      usage: {
        limits: async () => {
          calls.usage += 1
          return { data: { go: await usageFn() } }
        },
      },
      session: {
        stats: async (params) => {
          calls.stats += 1
          return statsFn ? statsFn(params) : { cost: 0 }
        },
      },
    },
    session: {
      list: async () => ({ data: [], cursor: {} }),
    },
    message: {
      list: async () => ({ data: [], cursor: {} }),
    },
  }
}

const catalog = new Map([
  [
    "model-a",
    {
      cost: { multipliers: [{ when: { utc_days: { in: ["fri"] } }, factor: 2 }] },
      go: { monthly_usage: { go: 100 } },
    },
  ],
  [
    "model-b",
    {
      cost: {},
      go: { monthly_usage: { go: 100 } },
    },
  ],
])

function summaryFor(sessionID) {
  return {
    catalogAvailable: true,
    rollingPct: 1,
    weeklyPct: 2,
    cyclePct: 3,
    steps: 1,
    uncachedTokens: 10,
    nonGoCost: 0,
    unmappedModels: [],
    sessionID,
  }
}

function createHarness({ usage = meterUsage(), summary = summaryFor, statsFn } = {}) {
  const scheduler = createScheduler()
  const calls = { usage: 0, stats: 0, summary: [] }
  let currentUsage = usage
  let usageError = false
  let currentCatalog = catalog
  const client = createClient(
    calls,
    async () => {
      if (usageError) throw new Error("usage offline")
      return currentUsage
    },
    statsFn,
  )
  const controller = createSpendController({
    client,
    now: () => NOW,
    timezone: "UTC",
    scheduler,
    cache: { goUsage: undefined },
    loadCatalog: async () => currentCatalog,
    loadSessionSummary: async (_client, sessionID, ranges, loadedCatalog, plan) => {
      calls.summary.push({ sessionID, ranges, loadedCatalog, plan })
      return summary(sessionID)
    },
  })
  return {
    controller,
    scheduler,
    calls,
    setUsage(next) {
      currentUsage = next
    },
    failUsage(next) {
      usageError = next
    },
    setCatalog(next) {
      currentCatalog = next
    },
  }
}

async function flush() {
  for (let i = 0; i < 5; i += 1) await new Promise((resolve) => setImmediate(resolve))
}

test("loads Go usage and session summary without local stats", async () => {
  const harness = createHarness()
  const { controller, calls } = harness
  const usage = meterUsage()
  harness.setUsage(usage)
  const states = []
  controller.subscribe((state) => states.push(state))

  controller.configure({
    goMode: true,
    sessionID: "s1",
    model: { providerID: "opencode-go", modelID: "model-a" },
  })
  await flush()

  const snapshot = controller.getSnapshot()
  assert.equal(calls.usage, 1)
  assert.equal(calls.stats, 0)
  assert.equal(calls.summary.length, 1)
  assert.equal(calls.summary[0].sessionID, "s1")
  assert.equal(calls.summary[0].plan, "go")
  assert.equal(calls.summary[0].loadedCatalog, catalog)
  assert.deepEqual(calls.summary[0].ranges, {
    rolling: rollingRange(usage.rolling.resetsAt),
    weekly: weeklyRange(usage.weekly.resetsAt),
    cycle: cycleRange(usage.monthly.resetsAt),
  })
  assert.equal(snapshot.goMode, true)
  assert.equal(snapshot.goPlan, "go")
  assert.equal(snapshot.selectedModelID, "model-a")
  assert.deepEqual(snapshot.goUsage, usage)
  assert.equal(snapshot.catalogAvailable, true)
  assert.equal(snapshot.peakFactor, 2)
  assert.equal(snapshot.summary.sessionID, "s1")
  assert.ok(states.every((state) => state.local.today === undefined))
  controller.dispose()
})

test("shows unavailable when the first Go usage request fails", async () => {
  const harness = createHarness()
  harness.failUsage(true)

  harness.controller.configure({
    goMode: true,
    sessionID: "s1",
    model: { providerID: "opencode-go", modelID: "model-a" },
  })
  await flush()

  assert.equal(harness.controller.getSnapshot().goUsage, null)
  assert.equal(harness.controller.getSnapshot().summary, undefined)
  assert.equal(harness.calls.stats, 0)
  harness.controller.dispose()
})

test("shows unavailable session summary when Go usage lacks reset timestamps", async () => {
  const malformed = meterUsage({ rolling: { percent: 10, limited: false } })
  const harness = createHarness({ usage: malformed })
  harness.controller.configure({
    goMode: true,
    sessionID: "s1",
    model: { providerID: "opencode-go", modelID: "model-a" },
  })
  await flush()

  const snapshot = harness.controller.getSnapshot()
  assert.equal(snapshot.goUsage, malformed)
  assert.equal(snapshot.summary, null)
  assert.equal(harness.calls.summary.length, 0)
  harness.controller.dispose()
})

test("retains last good Go usage when a later refresh fails", async () => {
  const harness = createHarness()
  const { controller, calls } = harness
  const usage = meterUsage()
  harness.setUsage(usage)
  controller.configure({
    goMode: true,
    sessionID: "s1",
    model: { providerID: "opencode-go", modelID: "model-a" },
  })
  await flush()

  const states = []
  controller.subscribe((state) => states.push(state))
  harness.failUsage(true)
  controller.notifyUsageUpdated()
  await flush()

  assert.equal(calls.usage, 2)
  assert.equal(controller.getSnapshot().goUsage, usage)
  assert.ok(states.length > 0)
  assert.ok(states.every((state) => state.goUsage === usage))
  controller.dispose()
})

test("same-session agent changes keep usage and summary and update peak state", async () => {
  const harness = createHarness()
  const { controller, calls } = harness
  controller.configure({
    goMode: true,
    sessionID: "s1",
    model: { providerID: "opencode-go", modelID: "model-a" },
  })
  await flush()
  const before = controller.getSnapshot()
  const states = []
  controller.subscribe((state) => states.push(state))

  controller.configure({
    goMode: true,
    sessionID: "s1",
    model: { providerID: "opencode-go", modelID: "model-b" },
  })
  await flush()

  const after = controller.getSnapshot()
  assert.equal(calls.summary.length, 1)
  assert.equal(after.goUsage, before.goUsage)
  assert.equal(after.summary, before.summary)
  assert.equal(after.selectedModelID, "model-b")
  assert.equal(after.peakFactor, 1)
  assert.ok(states.every((state) => state.goUsage === before.goUsage && state.summary !== undefined))
  controller.dispose()
})

test("session switches show loading for the new session without clearing Go usage", async () => {
  const harness = createHarness()
  const { controller, calls } = harness
  controller.configure({
    goMode: true,
    sessionID: "s1",
    model: { providerID: "opencode-go", modelID: "model-a" },
  })
  await flush()
  const first = controller.getSnapshot()
  const states = []
  controller.subscribe((state) => states.push(state))

  controller.configure({
    goMode: true,
    sessionID: "s2",
    model: { providerID: "opencode-go", modelID: "model-a" },
  })
  const immediate = controller.getSnapshot()
  assert.equal(immediate.summary, undefined)
  assert.equal(immediate.goUsage, first.goUsage)
  await flush()

  const final = controller.getSnapshot()
  assert.equal(final.sessionID, "s2")
  assert.equal(final.summary.sessionID, "s2")
  assert.equal(calls.summary.at(-1).sessionID, "s2")
  const sessionTwoStates = states.filter((state) => state.sessionID === "s2")
  assert.ok(sessionTwoStates.every((state) => state.goUsage !== null && state.summary !== null))
  assert.ok(sessionTwoStates.some((state) => state.summary === undefined))
  controller.dispose()
})

test("changes to Go reset timestamps clear stale summary before loading new windows", async () => {
  const harness = createHarness()
  const { controller, calls } = harness
  const firstUsage = meterUsage()
  harness.setUsage(firstUsage)
  controller.configure({
    goMode: true,
    sessionID: "s1",
    model: { providerID: "opencode-go", modelID: "model-a" },
  })
  await flush()
  const firstSummary = controller.getSnapshot().summary
  const secondUsage = meterUsage({
    rolling: { percent: 11, limited: false, resetsAt: firstUsage.rolling.resetsAt + 60_000 },
  })
  harness.setUsage(secondUsage)
  const states = []
  controller.subscribe((state) => states.push(state))

  controller.notifyUsageUpdated()
  await flush()

  const final = controller.getSnapshot()
  assert.equal(final.goUsage.rolling.resetsAt, secondUsage.rolling.resetsAt)
  assert.notEqual(final.summary, firstSummary)
  assert.equal(final.summary.sessionID, "s1")
  assert.equal(calls.summary.at(-1).ranges.rolling.to, secondUsage.rolling.resetsAt)
  assert.ok(
    states.some(
      (state) =>
        state.goUsage?.rolling.resetsAt === secondUsage.rolling.resetsAt && state.summary === undefined,
    ),
  )
  controller.dispose()
})

test("schedules one delayed follow-up refresh after a usage event", async () => {
  const harness = createHarness()
  const { controller, calls, scheduler } = harness
  controller.configure({
    goMode: true,
    sessionID: "s1",
    model: { providerID: "opencode-go", modelID: "model-a" },
  })
  await flush()
  assert.equal(calls.usage, 1)
  assert.equal(calls.summary.length, 1)

  controller.notifyUsageUpdated()
  await flush()
  assert.equal(calls.usage, 2)
  assert.equal(calls.summary.length, 2)
  assert.equal(scheduler.countTimeouts(5_000), 1)

  controller.notifyUsageUpdated()
  await flush()
  assert.equal(scheduler.countTimeouts(5_000), 1)
  assert.equal(calls.usage, 3)
  scheduler.runTimeout(5_000)
  await flush()

  assert.equal(calls.usage, 4)
  assert.equal(calls.summary.length, 4)
  assert.equal(scheduler.countTimeouts(5_000), 0)
  controller.dispose()
})

test("polls Go mode and clears timers on dispose", async () => {
  const harness = createHarness()
  const { controller, calls, scheduler } = harness
  controller.configure({
    goMode: true,
    sessionID: "s1",
    model: { providerID: "opencode-go", modelID: "model-a" },
  })
  await flush()
  assert.equal(calls.usage, 1)
  assert.equal(calls.summary.length, 1)

  scheduler.runIntervals()
  await flush()
  assert.equal(calls.usage, 2)
  assert.equal(calls.summary.length, 2)

  controller.dispose()
  assert.equal(scheduler.intervals.size, 0)
  assert.equal(scheduler.timeouts.size, 0)
  controller.notifyUsageUpdated()
  await flush()
  assert.equal(calls.usage, 2)
})

test("normalizes Go plan identifiers", () => {
  assert.equal(normalizeGoPlan("go-plus"), "go-plus")
  assert.equal(normalizeGoPlan("go-teams"), "go-teams")
  assert.equal(normalizeGoPlan("unknown"), "go")
})

test("does not persist first-load Go failure into shared cache", async () => {
  const cache = { goUsage: undefined }
  const calls = { usage: 0, stats: 0, summary: [] }
  const controller = createSpendController({
    client: createClient(calls, async () => {
      throw new Error("offline")
    }),
    now: () => NOW,
    timezone: "UTC",
    scheduler: createScheduler(),
    cache,
  })
  controller.configure({
    goMode: true,
    sessionID: "s1",
    model: { providerID: "opencode-go", modelID: "model-a" },
  })
  await flush()
  assert.equal(controller.getSnapshot().goUsage, null)
  assert.equal(cache.goUsage, undefined)
  controller.dispose()
})

test("keeps local dollar totals through session switches in non-Go mode", async () => {
  const scheduler = createScheduler()
  const calls = { usage: 0, stats: 0, summary: [] }
  const dayStart = dayRange(new Date(NOW)).from
  const statsFn = (params) => ({ cost: params.from === dayStart ? 1.5 : 40 })
  const usageFn = async () => {
    throw new Error("unexpected Go usage request")
  }
  const client = createClient(calls, usageFn, statsFn)
  client.message.list = async ({ sessionID }) => ({
    data: [
      {
        id: `m-${sessionID}`,
        time: { created: NOW },
        cost: sessionID === "s1" ? 0.25 : 0,
      },
    ],
    cursor: {},
  })
  const controller = createSpendController({
    client,
    now: () => NOW,
    timezone: "UTC",
    scheduler,
    cache: { goUsage: undefined },
  })

  controller.configure({
    goMode: false,
    sessionID: "s1",
    model: { providerID: "openrouter", modelID: "x" },
  })
  await flush()
  let snapshot = controller.getSnapshot()
  assert.equal(calls.usage, 0)
  assert.equal(snapshot.goMode, false)
  assert.equal(snapshot.local.today, 1.5)
  assert.equal(snapshot.local.month, 40)
  assert.equal(snapshot.local.sessionToday, 0.25)

  const states = []
  controller.subscribe((state) => states.push(state))
  controller.configure({
    goMode: false,
    sessionID: "s2",
    model: { providerID: "openrouter", modelID: "x" },
  })
  await flush()
  snapshot = controller.getSnapshot()
  assert.equal(snapshot.sessionID, "s2")
  assert.equal(snapshot.local.today, 1.5)
  assert.equal(snapshot.local.month, 40)
  assert.equal(snapshot.local.sessionToday, 0)
  assert.ok(states.every((state) => state.local.today === 1.5 && state.local.month === 40))
  controller.dispose()
})
