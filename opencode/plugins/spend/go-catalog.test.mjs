import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import { test } from "node:test"
import { GO_CATALOG_URL, createGoCatalogLoader, indexGoCatalog } from "./go-catalog.mjs"

const fixture = JSON.parse(readFileSync(new URL("./fixtures/go-models.json", import.meta.url), "utf8"))

test("indexes the committed Go catalog fixture by model ID", () => {
  const catalog = indexGoCatalog(fixture)
  assert.equal(catalog.get("deepseek-v4.1-flash-fast").go.monthly_usage.go, 20)
  assert.equal(catalog.get("gpt-6-luna").cost.text.input.overrides[0].when.context.gt, 272000)
  assert.equal(catalog.get("beam-contributor").go.monthly_usage, null)
})

test("skips catalog entries without finite numeric input and output prices", () => {
  const catalog = indexGoCatalog({
    data: [
      { id: "missing", cost: {} },
      { id: "bad-price", cost: { text: { input: { price: "1" }, output: { price: 2 } } } },
      { id: "nan-price", cost: { text: { input: { price: Number.NaN }, output: { price: 2 } } } },
      { id: "inf-price", cost: { text: { input: { price: 1 }, output: { price: Number.POSITIVE_INFINITY } } } },
      {
        id: "good",
        cost: { text: { input: { price: 1 }, output: { price: 2 } } },
        go: { monthly_usage: { go: 10 } },
      },
    ],
  })
  assert.deepEqual([...catalog.keys()], ["good"])
})

test("rejects malformed Go catalog responses", () => {
  assert.throws(() => indexGoCatalog(null), /invalid Go catalog/)
  assert.throws(() => indexGoCatalog({ data: [] }), /no usable models/)
  assert.throws(() => indexGoCatalog({ data: [{ id: "broken", cost: {} }] }), /no usable models/)
})

test("caches catalog success for its TTL, retries failures, and keeps stale data as fallback", async () => {
  let time = 0
  let calls = 0
  let fail = false
  const cache = { value: undefined, expiresAt: 0, retryAt: 0 }
  const response = {
    data: [
      {
        id: "test-model",
        cost: { text: { input: { price: 1 }, output: { price: 2 } } },
        go: { monthly_usage: { go: 10 } },
      },
    ],
  }
  const loader = createGoCatalogLoader({
    now: () => time,
    ttlMs: 100,
    retryMs: 50,
    cache,
    fetchImpl: async (url) => {
      assert.equal(url, GO_CATALOG_URL)
      calls += 1
      if (fail) throw new Error("offline")
      return { ok: true, json: async () => response }
    },
  })

  // Arrange / Act: first load fetches and populates the cache.
  const first = await loader()
  assert.equal(calls, 1)
  assert.equal(first.get("test-model").go.monthly_usage.go, 10)

  // Act: a second load within the TTL reuses the cached map.
  assert.equal(await loader(), first)
  assert.equal(calls, 1)

  // Act: after expiry, a failure returns the stale map and starts a retry window.
  time = 101
  fail = true
  assert.equal(await loader(), first)
  assert.equal(calls, 2)
  time = 120
  assert.equal(await loader(), first)
  assert.equal(calls, 2)

  // Act: after the retry window, a successful load replaces the stale map.
  time = 151
  fail = false
  const second = await loader()
  assert.equal(calls, 3)
  assert.notEqual(second, first)
})

test("returns null without hammering the endpoint when no catalog has ever loaded", async () => {
  let time = 0
  let calls = 0
  const loader = createGoCatalogLoader({
    now: () => time,
    retryMs: 50,
    cache: { value: undefined, expiresAt: 0, retryAt: 0 },
    fetchImpl: async () => {
      calls += 1
      return { ok: false, status: 503 }
    },
  })

  assert.equal(await loader(), null)
  time = 10
  assert.equal(await loader(), null)
  assert.equal(calls, 1)
})

test("aborts a hung catalog fetch and returns null", async () => {
  const loader = createGoCatalogLoader({
    timeoutMs: 5,
    cache: { value: undefined, expiresAt: 0, retryAt: 0 },
    fetchImpl: (_url, options) =>
      new Promise((_resolve, reject) => {
        assert.ok(options.signal instanceof AbortSignal)
        const keepAlive = setTimeout(() => reject(new Error("timeout did not abort")), 200)
        options.signal.addEventListener(
          "abort",
          () => {
            clearTimeout(keepAlive)
            reject(options.signal.reason)
          },
          { once: true },
        )
      }),
  })

  assert.equal(await loader(), null)
})

test("deduplicates concurrent catalog fetches", async () => {
  let calls = 0
  let finish
  const loader = createGoCatalogLoader({
    cache: { value: undefined, expiresAt: 0, retryAt: 0 },
    fetchImpl: () => {
      calls += 1
      return new Promise((resolve) => {
        finish = () =>
          resolve({
            ok: true,
            json: async () => ({
              data: [
                {
                  id: "test-model",
                  cost: { text: { input: { price: 1 }, output: { price: 2 } } },
                },
              ],
            }),
          })
      })
    },
  })
  const p1 = loader()
  const p2 = loader()
  assert.equal(calls, 1)
  finish()
  const [r1, r2] = await Promise.all([p1, p2])
  assert.equal(r1, r2)
  assert.equal(calls, 1)
})
