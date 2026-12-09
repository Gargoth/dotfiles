import { strict as assert } from "node:assert"
import { test } from "node:test"
import { activeSubagents } from "./active.mjs"

test("only running children of the current session are returned", async () => {
  const sessions = {
    parent: { id: "parent" },
    child: { id: "child", parentID: "parent", title: "Review" },
    sibling: { id: "sibling", parentID: "other" },
    nested: { id: "nested", parentID: "child" },
    idle: { id: "idle", parentID: "parent" },
  }
  const client = { session: {
    active: async () => ({ parent: {}, child: {}, sibling: {}, nested: {} }),
    get: async ({ sessionID }) => sessions[sessionID],
  } }

  assert.deepEqual(await activeSubagents(client, "parent"), [sessions.child])
})

test("a failed session lookup does not masquerade as an empty list", async () => {
  const client = { session: {
    active: async () => ({ child: {} }),
    get: async () => { throw new Error("disconnected") },
  } }

  await assert.rejects(activeSubagents(client, "parent"), /disconnected/)
})
