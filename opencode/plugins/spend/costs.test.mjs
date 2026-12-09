import assert from "node:assert/strict"
import { test } from "node:test"
import { dayRange, monthRange, sessionCostInRange, subagentCost } from "./costs.mjs"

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

test("sums assistant messages in range across root session and nested subagents", async () => {
  const range = { from: 1000, to: 2000 }
  const sessions = {
    root: { data: [{ id: "child", cost: 9 }], cursor: {} },
    child: { data: [{ id: "grandchild", cost: 9 }], cursor: {} },
    grandchild: { data: [], cursor: {} },
  }
  const messages = {
    root: {
      data: [
        { id: "r-after", time: { created: 2000 }, cost: 5 },
        { id: "r-in", time: { created: 1500 }, cost: 0.25 },
        { id: "r-start", time: { created: 1000 }, cost: 0.1 },
      ],
      cursor: {},
    },
    child: {
      data: [{ id: "c-in", time: { created: 1800 }, cost: 0.4 }],
      cursor: {},
    },
    grandchild: {
      data: [{ id: "g-in", time: { created: 1200 }, cost: 0.15 }],
      cursor: {},
    },
  }
  const client = {
    session: {
      list: async ({ parentID }) => sessions[parentID],
    },
    message: {
      list: async ({ sessionID, type, order, cursor }) => {
        assert.equal(type, "assistant")
        assert.equal(cursor, undefined)
        assert.equal(order, "desc")
        return messages[sessionID]
      },
    },
  }

  assert.ok(Math.abs((await sessionCostInRange(client, "root", range)) - 0.9) < 1e-10)
})

test("stops paginating messages once it hits a message older than range.from", async () => {
  const range = { from: 1000, to: 2000 }
  const calls = []
  const client = {
    session: {
      list: async () => ({ data: [], cursor: {} }),
    },
    message: {
      list: async (params) => {
        calls.push(params)
        if (!params.cursor) {
          return {
            data: [
              { id: "m1", time: { created: 1500 }, cost: 0.3 },
              { id: "m2", time: { created: 999 }, cost: 10 },
            ],
            cursor: { next: "older-page" },
          }
        }
        throw new Error("older page should not be fetched")
      },
    },
  }

  assert.ok(Math.abs((await sessionCostInRange(client, "root", range)) - 0.3) < 1e-10)
  assert.equal(calls.length, 1)
})

test("deduplicates repeated message IDs across pages and ignores missing cost", async () => {
  const range = { from: 1000, to: 2000 }
  const calls = []
  const pages = {
    first: {
      data: [
        { id: "m1", time: { created: 1900 }, cost: 0.2 },
        { id: "m2", time: { created: 1800 } },
      ],
      cursor: { next: "p2" },
    },
    p2: {
      data: [
        { id: "m1", time: { created: 1900 }, cost: 0.2 },
        { id: "m3", time: { created: 1700 }, cost: 0.35 },
      ],
      cursor: {},
    },
  }
  const client = {
    session: {
      list: async () => ({ data: [], cursor: {} }),
    },
    message: {
      list: async (params) => {
        calls.push(params)
        return pages[params.cursor ?? "first"]
      },
    },
  }

  assert.ok(Math.abs((await sessionCostInRange(client, "root", range)) - 0.55) < 1e-10)
  assert.equal(calls.length, 2)
  assert.equal(calls[0].order, "desc")
  assert.equal(calls[0].type, "assistant")
  assert.equal("order" in calls[1], false)
  assert.equal(calls[1].type, "assistant")
  assert.equal(calls[1].cursor, "p2")
})

test("propagates errors instead of returning a partial session range total", async () => {
  const range = { from: 1000, to: 2000 }
  const client = {
    session: {
      list: async ({ parentID }) =>
        parentID === "root" ? { data: [{ id: "child", cost: 0.5 }], cursor: {} } : { data: [], cursor: {} },
    },
    message: {
      list: async ({ sessionID }) => {
        if (sessionID === "root") {
          return { data: [{ id: "m1", time: { created: 1500 }, cost: 0.25 }], cursor: {} }
        }
        throw new Error("messages offline")
      },
    },
  }

  await assert.rejects(sessionCostInRange(client, "root", range), /messages offline/)
})
