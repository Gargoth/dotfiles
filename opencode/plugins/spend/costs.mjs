import { summarizeGoMessages } from "./go-estimate.mjs"

export function dayRange(now = new Date()) {
  return {
    from: new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime(),
    to: new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1).getTime(),
  }
}

export function monthRange(now = new Date()) {
  return {
    from: new Date(now.getFullYear(), now.getMonth(), 1).getTime(),
    to: new Date(now.getFullYear(), now.getMonth() + 1, 1).getTime(),
  }
}

const HOUR_MS = 60 * 60 * 1000
const DAY_MS = 24 * HOUR_MS

export function rollingRange(resetsAt) {
  return { from: resetsAt - 5 * HOUR_MS, to: resetsAt }
}

export function weeklyRange(resetsAt) {
  return { from: resetsAt - 7 * DAY_MS, to: resetsAt }
}

export function cycleRange(resetsAt) {
  const end = new Date(resetsAt)
  const start = new Date(resetsAt)
  const day = start.getUTCDate()
  start.setUTCDate(1)
  start.setUTCMonth(start.getUTCMonth() - 1)
  const lastDay = new Date(Date.UTC(start.getUTCFullYear(), start.getUTCMonth() + 1, 0)).getUTCDate()
  start.setUTCDate(Math.min(day, lastDay))
  return { from: start.getTime(), to: end.getTime() }
}

export async function descendants(client, sessionID) {
  const seen = new Set([sessionID])
  const pending = [sessionID]
  const children = []

  while (pending.length) {
    const parentID = pending.pop()
    const seenCursors = new Set()
    let cursor
    do {
      const page = await client.session.list(cursor ? { cursor, limit: 100 } : { parentID, limit: 100 })
      for (const child of page.data) {
        if (seen.has(child.id)) continue
        seen.add(child.id)
        children.push(child)
        pending.push(child.id)
      }
      cursor = page.cursor?.next
      if (cursor) {
        if (seenCursors.has(cursor)) throw new Error(`Repeated session pagination cursor: ${cursor}`)
        seenCursors.add(cursor)
      }
    } while (cursor)
  }

  return children
}

function listAssistantPage(client, sessionID, cursor) {
  // OpenAPI forbids `order` when `cursor` is provided; `type` must still be passed.
  const params = cursor
    ? { sessionID, type: "assistant", cursor, limit: 100 }
    : { sessionID, type: "assistant", order: "desc", limit: 100 }
  return client.message.list(params)
}

export async function sessionMessagesInRange(client, sessionID, range) {
  const seen = new Set()
  const seenCursors = new Set()
  const messages = []
  let cursor

  do {
    const page = await listAssistantPage(client, sessionID, cursor)
    let reachedBeforeRange = false
    for (const msg of page.data) {
      if (seen.has(msg.id)) continue
      seen.add(msg.id)
      if (msg.time.created < range.from) {
        reachedBeforeRange = true
        break
      }
      if (msg.time.created < range.to) messages.push(msg)
    }
    if (reachedBeforeRange) break
    cursor = page.cursor?.next
    if (cursor) {
      if (seenCursors.has(cursor)) throw new Error(`Repeated message pagination cursor: ${cursor}`)
      seenCursors.add(cursor)
    }
  } while (cursor)

  return messages
}

async function sessionMessagesCostInRange(client, sessionID, range) {
  const messages = await sessionMessagesInRange(client, sessionID, range)
  return messages.reduce((sum, msg) => sum + (msg.cost ?? 0), 0)
}

export async function sessionCostInRange(client, sessionID, range) {
  const list = await descendants(client, sessionID)
  const totals = await Promise.all(
    [sessionID, ...list.map((child) => child.id)].map((id) =>
      sessionMessagesCostInRange(client, id, range),
    ),
  )
  return totals.reduce((sum, cost) => sum + cost, 0)
}

export async function sessionGoSummary(client, sessionID, ranges, catalog, plan) {
  const list = await descendants(client, sessionID)
  const groups = await Promise.all(
    [sessionID, ...list.map((child) => child.id)].map((id) =>
      sessionMessagesInRange(client, id, ranges.cycle),
    ),
  )
  return summarizeGoMessages(groups.flat(), ranges, catalog, plan)
}
