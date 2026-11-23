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

export async function subagentCost(client, sessionID) {
  const seen = new Set([sessionID])
  const pending = [sessionID]
  let total = 0

  while (pending.length) {
    const parentID = pending.pop()
    let cursor
    do {
      const page = await client.session.list(cursor ? { cursor, limit: 100 } : { parentID, limit: 100 })
      for (const child of page.data) {
        if (seen.has(child.id)) continue
        seen.add(child.id)
        total += child.cost
        pending.push(child.id)
      }
      cursor = page.cursor.next
    } while (cursor)
  }

  return total
}
