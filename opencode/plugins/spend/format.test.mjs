import assert from "node:assert/strict"
import { test } from "node:test"
import { goMeterLines, spendSections } from "./format.mjs"

const usage = {
  rolling: { percent: 68, limited: false, resetsAt: new Date(2026, 11, 25, 19, 3).getTime() },
  weekly: { percent: 32, limited: false, resetsAt: new Date(2026, 11, 28, 13, 0).getTime() },
  monthly: { percent: 80, limited: false, resetsAt: new Date(2027, 0, 7, 9, 44).getTime() },
}

function goState(overrides = {}) {
  return {
    goMode: true,
    goPlan: "go",
    selectedModelID: "deepseek-v4.1-flash-fast",
    goUsage: usage,
    catalogAvailable: true,
    peakFactor: 1,
    summary: {
      catalogAvailable: true,
      rollingPct: 24.4,
      weeklyPct: 9.1,
      cyclePct: 5.1,
      steps: 52,
      uncachedTokens: 385000,
      nonGoCost: 0.6,
      unmappedModels: [],
    },
    local: {},
    ...overrides,
  }
}

test("formats Go allowance meters with reset labels", () => {
  const lines = goMeterLines({
    rolling: { percent: 17, limited: false, resetsAt: new Date(2026, 11, 25, 16, 0).getTime() },
    weekly: { percent: 11, limited: false, resetsAt: new Date(2026, 11, 28, 13, 0).getTime() },
    monthly: { percent: 69, limited: false, resetsAt: new Date(2027, 0, 7, 9, 44).getTime() },
  })

  assert.deepEqual(lines, [
    "Rolling: 17% (resets 16:00)",
    "Weekly: 11% (resets Mon 13:00)",
    "Monthly: 69% (resets Jan 7)",
  ])
})

test("marks limited Go allowance meters", () => {
  const resetsAt = new Date(2026, 11, 25, 16, 0).getTime()
  const lines = goMeterLines({
    rolling: { percent: 100, limited: true, resetsAt },
    weekly: { percent: 0, limited: false, resetsAt },
    monthly: { percent: 0, limited: false, resetsAt },
  })

  assert.equal(lines[0], "Rolling: 100% (limited, resets 16:00)")
})

test("shows unavailable for missing Go meter data", () => {
  const resetsAt = new Date(2026, 11, 25, 16, 0).getTime()
  const lines = goMeterLines({
    rolling: { limited: false, resetsAt },
    weekly: undefined,
    monthly: undefined,
  })

  assert.deepEqual(lines, [
    "Rolling: unavailable",
    "Weekly: unavailable",
    "Monthly: unavailable",
  ])
})

test("renders Go usage, a gapped session estimate, and non-Go extra cost", () => {
  assert.deepEqual(spendSections(goState({ peakFactor: 2 })), [
    {
      heading: "Go usage",
      gapBefore: false,
      lines: [
        "Rolling: 68% (resets 19:03)",
        "Weekly: 32% (resets Mon 13:00)",
        "Monthly: 80% (resets Jan 7)",
      ],
    },
    {
      heading: "Session Go (Go estimate, 2x now)",
      gapBefore: true,
      lines: [
        "Rolling: ~24%",
        "Weekly: ~9%",
        "Monthly: ~5%",
        "Non-Go: $0.60",
      ],
    },
  ])
})

test("formats zero, sub-one, and partial estimates", () => {
  const sections = spendSections(
    goState({
      summary: {
        catalogAvailable: true,
        rollingPct: 0,
        weeklyPct: 0.4,
        cyclePct: 1,
        steps: 3,
        uncachedTokens: 1200,
        nonGoCost: 0.001,
        unmappedModels: ["unknown-model"],
      },
    }),
  )

  assert.equal(sections[1].heading, "Session Go (Go estimate, partial)")
  assert.deepEqual(sections[1].lines, [
    "Rolling: 0%",
    "Weekly: <1%",
    "Monthly: ~1%",
  ])
})

test("falls back to exact session activity when the Go catalog is unavailable", () => {
  const sections = spendSections(
    goState({
      summary: {
        catalogAvailable: false,
        rollingPct: undefined,
        weeklyPct: undefined,
        cyclePct: undefined,
        steps: 52,
        uncachedTokens: 385000,
        nonGoCost: 0.6,
        unmappedModels: [],
      },
    }),
  )

  assert.equal(sections[1].heading, "Session Go (catalog unavailable, Go)")
  assert.deepEqual(sections[1].lines, [
    "52 Go messages, 385k tok",
    "Non-Go: $0.60",
  ])
  const rounded = spendSections(
    goState({
      summary: {
        catalogAvailable: false,
        rollingPct: undefined,
        weeklyPct: undefined,
        cyclePct: undefined,
        steps: 1,
        uncachedTokens: 999_600,
        nonGoCost: 0,
        unmappedModels: [],
      },
    }),
  )
  assert.deepEqual(rounded[1].lines, ["1 Go messages, 1M tok"])
})

test("shows loading and unavailable states without an unavailable flash on session load", () => {
  assert.deepEqual(spendSections(goState({ goUsage: undefined })), [
    { heading: "Go usage loading", gapBefore: false, lines: [] },
  ])
  assert.deepEqual(spendSections(goState({ goUsage: null })), [
    { heading: "Go usage unavailable", gapBefore: false, lines: [] },
  ])
  assert.equal(spendSections(goState({ summary: undefined }))[1].heading, "Session Go (loading, Go)")
  assert.equal(spendSections(goState({ summary: null }))[1].heading, "Session Go (unavailable, Go)")
})

test("keeps the non-Go dollar view and hides a redundant session row", () => {
  assert.deepEqual(
    spendSections({
      goMode: false,
      local: { today: 1.1348, sessionToday: 0, month: 397.3323 },
    }),
    [
      {
        heading: "Spend",
        gapBefore: false,
        lines: ["Today: $1.13", "Session today: $0.00", "Month: $397.33"],
      },
    ],
  )
  assert.deepEqual(
    spendSections({
      goMode: false,
      local: { today: 1.1348, sessionToday: 1.1348, month: 397.3323 },
    }),
    [
      {
        heading: "Spend",
        gapBefore: false,
        lines: ["Today: $1.13", "Month: $397.33"],
      },
    ],
  )
  assert.deepEqual(
    spendSections({ goMode: false, local: { today: undefined, sessionToday: undefined, month: undefined } }),
    [
      {
        heading: "Spend",
        gapBefore: false,
        lines: ["Today: unavailable", "Month: unavailable"],
      },
    ],
  )
})
