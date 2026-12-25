import { Plugin } from "@opencode/plugin/tui"
import { For, Show, createEffect, createSignal, onCleanup } from "solid-js"
import { dayRange, monthRange, sessionCostInRange } from "./costs.mjs"
import { formatShare, goMeterLines } from "./format.mjs"

type GoMeter = { percent: number; limited: boolean; resetsAt: number }
type GoUsage = { rolling: GoMeter; weekly: GoMeter; monthly: GoMeter }

function Spend(props: { context: Plugin.Context; sessionID: string }) {
  const [goUsage, setGoUsage] = createSignal<GoUsage | null>()
  const [sessionToday, setSessionToday] = createSignal<number>()
  const [today, setToday] = createSignal<number>()
  const [month, setMonth] = createSignal<number>()
  const goMode = () => props.context.ui.model.current()?.providerID === "opencode-go"
  const money = new Intl.NumberFormat("en-US", { style: "currency", currency: "USD" })
  const format = (value: number | undefined) => (value === undefined ? "unavailable" : money.format(value))
  const todayMoney = () => format(today())
  const sessionMoney = () => format(sessionToday())
  const todayShare = () => formatShare(today(), month())
  const sessionShare = () => formatShare(sessionToday(), month())

  createEffect(() => {
    const sessionID = props.sessionID
    const go = goMode()
    let disposed = false
    let running = false
    let pending = false
    let goRunning = false
    let goPending = false
    let midnight: ReturnType<typeof setTimeout>
    setGoUsage(undefined)
    setSessionToday(undefined)
    setToday(undefined)
    setMonth(undefined)

    async function refresh() {
      if (running) {
        pending = true
        return
      }
      running = true
      do {
        pending = false
        const range = dayRange()
        const monthlyRange = monthRange()
        const [sessionDaily, daily, monthly] = await Promise.allSettled([
          sessionCostInRange(props.context.client, sessionID, range),
          // shortcut: statistics use message start times and omit some usage, upgrade when a complete cost API exists.
          props.context.client.experimental.session.stats({
            ...range,
            timezone: Intl.DateTimeFormat().resolvedOptions().timeZone,
            tools: "none",
          }),
          props.context.client.experimental.session.stats({
            ...monthlyRange,
            timezone: Intl.DateTimeFormat().resolvedOptions().timeZone,
            tools: "none",
          }),
        ])
        if (disposed) return
        if (range.from !== dayRange().from) {
          setSessionToday(undefined)
          setToday(undefined)
          pending = true
        } else {
          setSessionToday(sessionDaily.status === "fulfilled" ? sessionDaily.value : undefined)
          setToday(daily.status === "fulfilled" ? daily.value.cost : undefined)
        }
        if (monthlyRange.from !== monthRange().from) {
          setMonth(undefined)
          pending = true
        } else {
          setMonth(monthly.status === "fulfilled" ? monthly.value.cost : undefined)
        }
      } while (pending)
      running = false
    }

    async function refreshGo() {
      if (goRunning) {
        goPending = true
        return
      }
      goRunning = true
      do {
        goPending = false
        try {
          const response = await props.context.client.experimental.usage.limits()
          if (disposed) return
          setGoUsage(response?.data?.go ?? null)
        } catch {
          if (disposed) return
          setGoUsage(null)
        }
      } while (goPending)
      goRunning = false
    }

    function scheduleMidnight() {
      midnight = setTimeout(() => {
        setSessionToday(undefined)
        setToday(undefined)
        if (new Date().getDate() === 1) setMonth(undefined)
        void refresh()
        scheduleMidnight()
      }, Math.max(1, dayRange().to - Date.now()))
    }

    const stopUsage = props.context.data.on("session.usage.updated", () => {
      void refresh()
      if (go) void refreshGo()
    })
    const stopCreated = props.context.data.on("session.created", () => void refresh())
    const stopDeleted = props.context.data.on("session.deleted", () => void refresh())
    const interval = setInterval(() => void refresh(), 30_000)
    const goInterval = go ? setInterval(() => void refreshGo(), 60_000) : undefined
    scheduleMidnight()
    void refresh()
    if (go) void refreshGo()

    onCleanup(() => {
      disposed = true
      stopUsage()
      stopCreated()
      stopDeleted()
      clearInterval(interval)
      if (goInterval) clearInterval(goInterval)
      clearTimeout(midnight)
    })
  })

  return (
    <box>
      <Show
        when={goMode()}
        fallback={
          <>
            <text fg={props.context.theme.text.base}><b>Spend</b></text>
            <text fg={props.context.theme.text.muted}>Today: {todayMoney()}</text>
            <Show when={sessionMoney() !== todayMoney()}>
              <text fg={props.context.theme.text.muted}>Session today: {sessionMoney()}</text>
            </Show>
            <text fg={props.context.theme.text.muted}>Month: {format(month())}</text>
          </>
        }
      >
        <Show
          when={goUsage()}
          fallback={<text fg={props.context.theme.text.base}><b>Go usage unavailable</b></text>}
        >
          <text fg={props.context.theme.text.base}><b>Go usage</b></text>
          <For each={goMeterLines(goUsage())}>
            {(line) => <text fg={props.context.theme.text.muted}>{line}</text>}
          </For>
        </Show>
        <text fg={props.context.theme.text.base}><b>Local share</b></text>
        <text fg={props.context.theme.text.muted}>Today: {todayShare()}</text>
        <Show when={sessionShare() !== todayShare()}>
          <text fg={props.context.theme.text.muted}>Session today: {sessionShare()}</text>
        </Show>
      </Show>
    </box>
  )
}

export default Plugin.define({
  id: "local.spend.tui",
  setup(context) {
    return context.ui.slot({
      append: "sidebar.content",
      render: (props) => <Spend context={context} sessionID={props.sessionID} />,
    })
  },
})
