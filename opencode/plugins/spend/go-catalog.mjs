export const GO_CATALOG_URL = "https://opencode.ai/inference/go/v1/models"

export function indexGoCatalog(response) {
  if (!response || !Array.isArray(response.data)) throw new Error("invalid Go catalog response")
  const models = new Map()
  for (const raw of response.data) {
    if (!raw || typeof raw.id !== "string") continue
    const input = raw.cost?.text?.input
    const output = raw.cost?.text?.output
    if (typeof input?.price !== "number" || typeof output?.price !== "number") continue
    models.set(raw.id, raw)
  }
  if (models.size === 0) throw new Error("Go catalog has no usable models")
  return models
}

export function createGoCatalogLoader({
  fetchImpl = (url, options) => fetch(url, options),
  now = () => Date.now(),
  ttlMs = 6 * 60 * 60 * 1000,
  retryMs = 5 * 60 * 1000,
  timeoutMs = 30_000,
  cache = { value: undefined, expiresAt: 0, retryAt: 0 },
} = {}) {
  return async function load() {
    const time = now()
    if (cache.value && cache.expiresAt > time) return cache.value
    if (time < cache.retryAt) return cache.value ?? null
    try {
      const response = await fetchImpl(GO_CATALOG_URL, { signal: AbortSignal.timeout(timeoutMs) })
      if (!response.ok) throw new Error(`Go catalog request failed: ${response.status}`)
      const value = indexGoCatalog(await response.json())
      cache.value = value
      cache.expiresAt = time + ttlMs
      cache.retryAt = 0
      return value
    } catch {
      cache.retryAt = time + retryMs
      return cache.value ?? null
    }
  }
}

export const loadGoCatalog = createGoCatalogLoader()
