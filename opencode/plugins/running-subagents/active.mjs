export async function activeSubagents(client, parentID) {
  const active = await client.session.active()
  const sessions = await Promise.all(
    Object.keys(active).map((sessionID) => client.session.get({ sessionID })),
  )
  return sessions.filter((session) => session.parentID === parentID)
}
