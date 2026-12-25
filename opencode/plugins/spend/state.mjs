import {
  cycleRange,
  dayRange,
  monthRange,
  rollingRange,
  sessionCostInRange,
  sessionGoSummary,
  weeklyRange,
} from "./costs.mjs"
import { loadGoCatalog } from "./go-catalog.mjs"
import { matchMultiplier } from "./go-estimate.mjs"

const POLL_MS = 30_000
const FOLLOW_UP_MS = 5_000

const defaultScheduler = {
  setTimeout: (fn, ms) => setTimeout(fn, ms),
  clearTimeout: (id) => clearTimeout(id),
  setInterval: (fn, ms) => setInterval(fn, ms),
  clearInterval: (id) => clearInterval(id),
}

export const sharedSpendCache = { goUsage: undefined }

export function normalizeGoPlan(value) {
  if (value === "go" || value === "go-plus" || value === "go-teams") return value
  return "go"
}

function rangesFromUsage(usage) {
  if (!usage) return undefined
  const rollingResetsAt = usage.rolling?.resetsAt
  const weeklyResetsAt = usage.weekly?.resetsAt
  const monthlyResetsAt = usage.monthly?.resetsAt
  if (
    !Number.isFinite(rollingResetsAt) ||
    !Number.isFinite(weeklyResetsAt) ||
    !Number.isFinite(monthlyResetsAt)
  ) {
    return undefined
  }
  return {
    rolling: rollingRange(rollingResetsAt),
    weekly: weeklyRange(weeklyResetsAt),
    cycle: cycleRange(monthlyResetsAt),
  }
}

function usageWindowKey(usage) {
  if (!usage) return undefined
  return [usage.rolling?.resetsAt, usage.weekly?.resetsAt, usage.monthly?.resetsAt].join("|")
}

export function createSpendController({
  client,
  goPlan = "go",
  timezone = Intl.DateTimeFormat().resolvedOptions().timeZone,
  now = () => Date.now(),
  scheduler = defaultScheduler,
  loadCatalog = loadGoCatalog,
  loadSessionSummary = sessionGoSummary,
  cache = sharedSpendCache,
} = {}) {
  const plan = normalizeGoPlan(goPlan)
  let disposed = false
  let goMode = false
  let sessionID
  let selectedModelID
  let goUsage = cache.goUsage
  let catalog
  let summary
  let summaryKey
  let today
  let sessionToday
  let month

  let goRunning = false
  let goPending = false
  let summaryRunning = false
  let summaryPending = false
  let localRunning = false
  let localPending = false
  let pollInterval
  let followUp
  let midnight

  const listeners = new Set()

  function peakFactor() {
    if (!catalog || !selectedModelID) return 1
    const model = catalog.get(selectedModelID)
    if (!model) return 1
    return matchMultiplier(model.cost?.multipliers, now())
  }

  function snapshot() {
    return {
      goMode,
      sessionID,
      goPlan: plan,
      selectedModelID,
      goUsage,
      catalogAvailable: Boolean(catalog),
      peakFactor: peakFactor(),
      summary,
      local: { today, sessionToday, month },
    }
  }

  let current = snapshot()

  function publish() {
    if (disposed) return
    current = snapshot()
    for (const listener of listeners) listener(current)
  }

  function currentSummaryKey() {
    if (!sessionID || !goUsage) return undefined
    const ranges = rangesFromUsage(goUsage)
    if (!ranges) return undefined
    return [sessionID, ranges.rolling.to, ranges.weekly.to, ranges.cycle.to, plan].join("|")
  }

  function ensureSummary() {
    if (!goMode || !sessionID || disposed) return
    const key = currentSummaryKey()
    if (!key) {
      if (goUsage && summary === undefined) {
        summary = null
        publish()
      }
      return
    }
    if (summaryKey !== key) {
      summary = undefined
      summaryKey = key
      publish()
    }
    void refreshSummary()
  }

  async function refreshGo() {
    if (!goMode || disposed) return
    if (goRunning) {
      goPending = true
      return
    }
    goRunning = true
    do {
      goPending = false
      const previousKey = usageWindowKey(goUsage)
      try {
        const response = await client.experimental.usage.limits()
        if (disposed) return
        if (!goMode) continue
        const usage = response?.data?.go ?? null
        cache.goUsage = usage
        goUsage = usage
        const windowChanged = usageWindowKey(usage) !== previousKey
        const validWindows = Boolean(usage && rangesFromUsage(usage))
        if (windowChanged) {
          summary = usage && !validWindows ? null : undefined
          summaryKey = undefined
        } else if (usage && !validWindows && summary === undefined) {
          summary = null
        }
        publish()
        if (windowChanged && validWindows) ensureSummary()
      } catch {
        if (disposed) return
        if (goUsage === undefined) {
          goUsage = null
          cache.goUsage = null
          publish()
        }
      }
    } while (goPending && !disposed)
    goRunning = false
  }

  async function refreshSummary() {
    if (!goMode || !sessionID || !goUsage || disposed) return
    const key = currentSummaryKey()
    if (!key) return
    if (summaryKey !== key) {
      summary = undefined
      summaryKey = key
      publish()
    }
    if (summaryRunning) {
      summaryPending = true
      return
    }

    summaryRunning = true
    do {
      summaryPending = false
      const requestKey = summaryKey
      const requestSession = sessionID
      let loadedCatalog
      try {
        loadedCatalog = await loadCatalog()
      } catch {
        loadedCatalog = null
      }
      if (disposed) return
      if (catalog !== loadedCatalog) {
        catalog = loadedCatalog
        publish()
      }
      if (!goMode || !sessionID) break
      const ranges = rangesFromUsage(goUsage)
      if (!ranges) {
        if (summary === undefined) {
          summary = null
          publish()
        }
        break
      }
      if (summaryKey !== requestKey || sessionID !== requestSession) {
        summaryPending = true
        continue
      }
      let result
      let failed = false
      try {
        result = await loadSessionSummary(client, requestSession, ranges, loadedCatalog, plan)
      } catch {
        failed = true
      }
      if (disposed) return
      if (!goMode || summaryKey !== requestKey || sessionID !== requestSession) {
        if (goMode) summaryPending = true
        continue
      }
      if (failed) {
        if (summary === undefined) {
          summary = null
          publish()
        }
      } else {
        summary = result
        publish()
      }
    } while (summaryPending && !disposed)
    summaryRunning = false
  }

  async function refreshLocal() {
    if (goMode || !sessionID || disposed) return
    if (localRunning) {
      localPending = true
      return
    }
    localRunning = true
    const stats = (target) =>
      // shortcut: statistics use message start times and omit some usage, upgrade when a complete cost API exists.
      client.experimental.session.stats({
        ...target,
        timezone,
        tools: "none",
      })
    do {
      localPending = false
      const requestSession = sessionID
      const range = dayRange(new Date(now()))
      const monthlyRange = monthRange(new Date(now()))
      const [sessionDaily, daily, monthly] = await Promise.allSettled([
        sessionCostInRange(client, requestSession, range),
        stats(range),
        stats(monthlyRange),
      ])
      if (disposed) return
      if (goMode) break
      if (sessionID !== requestSession) {
        localPending = true
        continue
      }
      if (range.from !== dayRange(new Date(now())).from) {
        sessionToday = undefined
        today = undefined
        localPending = true
      } else {
        sessionToday = sessionDaily.status === "fulfilled" ? sessionDaily.value : undefined
        today = daily.status === "fulfilled" ? daily.value.cost : undefined
      }
      if (monthlyRange.from !== monthRange(new Date(now())).from) {
        month = undefined
        localPending = true
      } else {
        month = monthly.status === "fulfilled" ? monthly.value.cost : undefined
      }
      publish()
    } while (localPending && !disposed)
    localRunning = false
  }

  function poll() {
    if (disposed) return
    if (goMode) {
      void refreshGo()
      void refreshSummary()
    } else {
      void refreshLocal()
    }
  }

  function scheduleMidnight() {
    if (disposed || midnight !== undefined) return
    const delay = Math.max(1, dayRange(new Date(now())).to - now())
    midnight = scheduler.setTimeout(() => {
      midnight = undefined
      if (disposed) return
      const date = new Date(now())
      if (today !== undefined || sessionToday !== undefined || month !== undefined) {
        today = undefined
        sessionToday = undefined
        if (date.getDate() === 1) month = undefined
        publish()
      }
      if (!goMode) void refreshLocal()
      scheduleMidnight()
    }, delay)
  }

  function configure({ goMode: nextGoMode, sessionID: nextSessionID, model }) {
    if (disposed) return
    const nextGo = Boolean(nextGoMode)
    const nextModelID = model?.providerID === "opencode-go" ? model.modelID : undefined
    const modeChanged = nextGo !== goMode
    const sessionChanged = nextSessionID !== sessionID
    const modelChanged = nextModelID !== selectedModelID
    goMode = nextGo
    sessionID = nextSessionID
    selectedModelID = nextModelID

    if (sessionChanged) {
      summary = undefined
      summaryKey = undefined
      sessionToday = undefined
    }
    if (modeChanged || sessionChanged || modelChanged) publish()
    if (pollInterval === undefined && sessionID) {
      pollInterval = scheduler.setInterval(poll, POLL_MS)
    }
    scheduleMidnight()

    const needsRefresh = modeChanged || sessionChanged
    if (goMode) {
      if (needsRefresh) void refreshGo()
      if (needsRefresh && goUsage) ensureSummary()
    } else if (needsRefresh) {
      void refreshLocal()
    }
  }

  function notifyUsageUpdated() {
    if (disposed) return
    if (goMode) {
      void refreshGo()
      void refreshSummary()
      if (followUp !== undefined) scheduler.clearTimeout(followUp)
      followUp = scheduler.setTimeout(() => {
        followUp = undefined
        if (disposed || !goMode) return
        void refreshGo()
        void refreshSummary()
      }, FOLLOW_UP_MS)
    } else {
      void refreshLocal()
    }
  }

  function notifySessionsChanged() {
    if (disposed) return
    if (goMode) {
      void refreshGo()
      void refreshSummary()
    } else {
      void refreshLocal()
    }
  }

  function subscribe(listener) {
    listeners.add(listener)
    return () => listeners.delete(listener)
  }

  function dispose() {
    disposed = true
    if (pollInterval !== undefined) scheduler.clearInterval(pollInterval)
    if (followUp !== undefined) scheduler.clearTimeout(followUp)
    if (midnight !== undefined) scheduler.clearTimeout(midnight)
    listeners.clear()
  }

  return {
    getSnapshot: () => current,
    subscribe,
    configure,
    notifyUsageUpdated,
    notifySessionsChanged,
    dispose,
  }
}
