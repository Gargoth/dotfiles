import assert from "node:assert/strict"
import { test } from "node:test"
import { dayRange, monthRange, subagentCost } from "./costs.mjs"

test("counts paginated and nested subagents once", async () => {
  // A repeated child must not be billed twice.
  const pages = {
    root: { data: [{ id: "a", cost: 0.1 }], cursor: { next: "next" } },
    next: { data: [{ id: "a", cost: 0.1 }, { id: "b", cost: 0.2 }], cursor: {} },
    a: { data: [{ id: "nested", cost: 0.3 }], cursor: {} },
    b: { data: [], cursor: {} },
    nested: { data: [], cursor: {} },
  }
  const client = { session: { list: async ({ parentID, cursor }) => pages[cursor ?? parentID] } }
  assert.ok(Math.abs((await subagentCost(client, "root")) - 0.6) < 1e-10)
})

test("does not report a partial subagent total when a page fails", async () => {
  // An incomplete tree must be shown as unavailable rather than a misleading total.
  const client = { session: { list: async () => { throw new Error("offline") } } }
  await assert.rejects(subagentCost(client, "root"), /offline/)
})

test("uses local calendar midnights across daylight saving transitions", () => {
  // A local day can be 23 hours long, not a fixed 24-hour duration.
  const previous = process.env.TZ
  process.env.TZ = "America/New_York"
  try {
    const range = dayRange(new Date("2026-03-08T16:00:00Z"))
    assert.equal(new Date(range.from).toISOString(), "2026-03-08T05:00:00.000Z")
    assert.equal(new Date(range.to).toISOString(), "2026-03-09T04:00:00.000Z")
  } finally {
    if (previous === undefined) delete process.env.TZ
    else process.env.TZ = previous
  }
})

test("uses local month boundaries across daylight saving and year changes", () => {
  const previous = process.env.TZ
  process.env.TZ = "America/New_York"
  try {
    const march = monthRange(new Date("2026-03-15T12:00:00Z"))
    assert.equal(new Date(march.from).toISOString(), "2026-03-01T05:00:00.000Z")
    assert.equal(new Date(march.to).toISOString(), "2026-04-01T04:00:00.000Z")

    const december = monthRange(new Date("2026-12-31T12:00:00Z"))
    assert.equal(new Date(december.from).toISOString(), "2026-12-01T05:00:00.000Z")
    assert.equal(new Date(december.to).toISOString(), "2027-01-01T05:00:00.000Z")

    const january = monthRange(new Date("2027-01-01T05:00:00Z"))
    assert.equal(january.from, december.to)
    assert.equal(new Date(january.to).toISOString(), "2027-02-01T05:00:00.000Z")
  } finally {
    if (previous === undefined) delete process.env.TZ
    else process.env.TZ = previous
  }
})
