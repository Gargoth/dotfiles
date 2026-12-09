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

export async function descendants(client, sessionID) {
  const seen = new Set([sessionID])
  const pending = [sessionID]
  const children = []

  while (pending.length) {
    const parentID = pending.pop()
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
    } while (cursor)
  }

  return children
}

export async function subagentCost(client, sessionID, children) {
  const list = children ?? await descendants(client, sessionID)
  return list.reduce((total, child) => total + child.cost, 0)
}

async function sessionMessagesCostInRange(client, sessionID, range) {
  const seen = new Set()
  let total = 0
  let cursor

  do {
    // OpenAPI forbids `order` when `cursor` is provided; `type` must still be passed.
    const page = await client.message.list(
      cursor
        ? { sessionID, type: "assistant", cursor, limit: 100 }
        : { sessionID, type: "assistant", order: "desc", limit: 100 },
    )
    let reachedBeforeRange = false
    for (const msg of page.data) {
      if (seen.has(msg.id)) continue
      seen.add(msg.id)
      if (msg.time.created < range.from) {
        reachedBeforeRange = true
        break
      }
      if (msg.time.created < range.to) {
        total += msg.cost ?? 0
      }
    }
    if (reachedBeforeRange) break
    cursor = page.cursor?.next
  } while (cursor)

  return total
}

export async function sessionCostInRange(client, sessionID, range, children) {
  const list = children ?? await descendants(client, sessionID)
  const totals = await Promise.all(
    [sessionID, ...list.map((child) => child.id)].map((id) =>
      sessionMessagesCostInRange(client, id, range),
    ),
  )
  return totals.reduce((sum, cost) => sum + cost, 0)
}
