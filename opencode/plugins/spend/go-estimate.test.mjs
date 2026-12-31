import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import { test } from "node:test"
import { sessionGoSummary } from "./costs.mjs"
import { indexGoCatalog } from "./go-catalog.mjs"
import { estimateGoMessage, matchMultiplier, summarizeGoMessages } from "./go-estimate.mjs"

const fixtureCatalog = indexGoCatalog(
  JSON.parse(readFileSync(new URL("./fixtures/go-models.json", import.meta.url), "utf8")),
)

function close(actual, expected, tolerance = 1e-9) {
  assert.ok(Math.abs(actual - expected) < tolerance, `expected ${actual} to be within ${tolerance} of ${expected}`)
}

function pricingCatalog() {
  return indexGoCatalog({
    data: [
      {
        id: "test-model",
        cost: { text: { input: { price: 1 }, output: { price: 1 } } },
        go: { monthly_usage: { go: 100 } },
      },
      {
        id: "free-model",
        cost: { text: { input: { price: 1 }, output: { price: 1 } } },
        go: { monthly_usage: null },
      },
    ],
  })
}

function goMessage(created, overrides = {}) {
  return {
    id: `m-${created}`,
    model: { providerID: "opencode-go", id: "test-model" },
    time: { created },
    tokens: {
      input: 1_000_000,
      output: 250_000,
      reasoning: 250_000,
      cache: { read: 500_000, write: 0 },
    },
    cost: 0,
    ...overrides,
  }
}

const ranges = {
  cycle: { from: 100, to: 1000 },
  weekly: { from: 400, to: 900 },
  rolling: { from: 700, to: 850 },
}

test("matches weekday UTC peak multiplier boundaries", () => {
  const model = fixtureCatalog.get("deepseek-v4.1-flash")
  const multipliers = model.cost.multipliers
  assert.equal(matchMultiplier(multipliers, Date.UTC(2026, 11, 25, 0, 59)), 1)
  assert.equal(matchMultiplier(multipliers, Date.UTC(2026, 11, 25, 1, 0)), 2)
  assert.equal(matchMultiplier(multipliers, Date.UTC(2026, 11, 25, 3, 59)), 2)
  assert.equal(matchMultiplier(multipliers, Date.UTC(2026, 11, 25, 4, 0)), 1)
  assert.equal(matchMultiplier(multipliers, Date.UTC(2026, 11, 25, 6, 0)), 2)
  assert.equal(matchMultiplier(multipliers, Date.UTC(2026, 11, 25, 9, 59)), 2)
  assert.equal(matchMultiplier(multipliers, Date.UTC(2026, 11, 25, 10, 0)), 1)
  assert.equal(matchMultiplier(multipliers, Date.UTC(2026, 11, 26, 2, 0)), 1)
  assert.equal(matchMultiplier(multipliers, Date.UTC(2026, 11, 28, 6, 0)), 2)
})

test("applies catalog token prices, long-context overrides, and cheapest cache-write tier", () => {
  const luna = fixtureCatalog.get("gpt-6-luna")
  const base = estimateGoMessage(
    {
      time: { created: Date.UTC(2026, 11, 25, 2, 0) },
      tokens: {
        input: 1000,
        output: 200,
        reasoning: 100,
        cache: { read: 100, write: 50 },
      },
    },
    luna,
    "go",
  )
  close(base.pctOfMonthly, (0.00025725 * 100) / 15, 1e-9)

  const long = estimateGoMessage(
    {
      time: { created: Date.UTC(2026, 11, 25, 2, 0) },
      tokens: {
        input: 272001,
        output: 100,
        reasoning: 0,
        cache: { read: 0, write: 0 },
      },
    },
    luna,
    "go",
  )
  close(long.pctOfMonthly, (0.0544752 * 100) / 15, 1e-9)
})

test("applies peak multipliers to monthly quota consumption", () => {
  const fast = fixtureCatalog.get("deepseek-v4.1-flash-fast")
  const msg = (created) => ({
    time: { created },
    tokens: { input: 1_000_000, output: 0, reasoning: 0, cache: { read: 0, write: 0 } },
  })
  close(estimateGoMessage(msg(Date.UTC(2026, 11, 25, 2, 0)), fast, "go").pctOfMonthly, 3, 1e-9)
  close(estimateGoMessage(msg(Date.UTC(2026, 11, 25, 4, 0)), fast, "go").pctOfMonthly, 1.5, 1e-9)
})

test("treats free models as zero quota and unknown plan or model as unmapped", () => {
  const catalog = pricingCatalog()
  const tokens = { input: 1_000_000, output: 0, reasoning: 0, cache: { read: 0, write: 0 } }
  assert.deepEqual(
    estimateGoMessage({ time: { created: 500 }, tokens }, catalog.get("free-model"), "go"),
    { pctOfMonthly: 0, mapped: true },
  )
  assert.deepEqual(
    estimateGoMessage({ time: { created: 500 }, tokens }, catalog.get("test-model"), "unknown"),
    { pctOfMonthly: undefined, mapped: false },
  )
})

test("summarizes cycle, weekly, and rolling Go shares with exact activity and non-Go cost", () => {
  const catalog = pricingCatalog()
  const messages = [
    goMessage(800),
    goMessage(500),
    goMessage(200),
    goMessage(600, { tokens: undefined }),
    goMessage(50),
    {
      id: "paid",
      model: { providerID: "openrouter", id: "gemini" },
      time: { created: 750 },
      cost: 0.6,
    },
  ]
  assert.deepEqual(summarizeGoMessages(messages, ranges, catalog, "go"), {
    catalogAvailable: true,
    rollingPct: 7.5,
    weeklyPct: 6,
    cyclePct: 4.5,
    steps: 4,
    uncachedTokens: 4_500_000,
    nonGoCost: 0.6,
    unmappedModels: [],
  })
})

test("marks missing Go models as partial and skips their quota", () => {
  const catalog = pricingCatalog()
  const messages = [
    goMessage(800),
    goMessage(800, { id: "ghost", model: { providerID: "opencode-go", id: "ghost" } }),
    goMessage(800, { id: "empty-id", model: { providerID: "opencode-go", id: "" } }),
    goMessage(800, { id: "free", model: { providerID: "opencode-go", id: "free-model" } }),
  ]
  const summary = summarizeGoMessages(messages, ranges, catalog, "go")
  close(summary.cyclePct, 1.5)
  close(summary.weeklyPct, 3)
  close(summary.rollingPct, 7.5)
  assert.deepEqual(summary.unmappedModels, ["ghost", "unknown"])
  assert.equal(summary.steps, 4)
})

test("keeps exact activity when no Go catalog is available", () => {
  const summary = summarizeGoMessages([goMessage(800), goMessage(500)], ranges, null, "go")
  assert.equal(summary.catalogAvailable, false)
  assert.equal(summary.rollingPct, undefined)
  assert.equal(summary.weeklyPct, undefined)
  assert.equal(summary.cyclePct, undefined)
  assert.equal(summary.steps, 2)
  assert.equal(summary.uncachedTokens, 3_000_000)
})

test("sums the current session family once per session", async () => {
  const calls = []
  const pages = {
    root: [
      {
        data: [
          goMessage(800),
          goMessage(50, { id: "junk" }),
        ],
        cursor: {},
      },
    ],
    child: [
      {
        data: [
          goMessage(500),
          {
            id: "child-paid",
            model: { providerID: "openrouter", id: "gemini" },
            time: { created: 700 },
            cost: 0.25,
          },
        ],
        cursor: {},
      },
    ],
  }
  const client = {
    session: {
      list: async ({ parentID }) =>
        parentID === "root" ? { data: [{ id: "child" }], cursor: {} } : { data: [], cursor: {} },
    },
    message: {
      list: async (params) => {
        calls.push(params)
        return pages[params.sessionID][0]
      },
    },
  }
  const summary = await sessionGoSummary(client, "root", ranges, pricingCatalog(), "go")
  assert.equal(summary.steps, 2)
  close(summary.rollingPct, 7.5)
  close(summary.weeklyPct, 6)
  close(summary.cyclePct, 3)
  assert.equal(summary.nonGoCost, 0.25)
  assert.equal(calls.length, 2)
  assert.ok(calls.every((call) => call.type === "assistant" && call.order === "desc"))
})
