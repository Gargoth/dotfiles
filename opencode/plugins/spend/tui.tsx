import { Plugin } from "@opencode/plugin/tui"
import { createEffect, createSignal, onCleanup } from "solid-js"
import { dayRange, descendants, monthRange, sessionCostInRange, subagentCost } from "./costs.mjs"

function Spend(props: { context: Plugin.Context; sessionID: string }) {
  const [subagents, setSubagents] = createSignal<number>()
  const [sessionToday, setSessionToday] = createSignal<number>()
  const [today, setToday] = createSignal<number>()
  const [month, setMonth] = createSignal<number>()
  const money = new Intl.NumberFormat("en-US", { style: "currency", currency: "USD" })
  const format = (value: number | undefined) => (value === undefined ? "unavailable" : money.format(value))

  createEffect(() => {
    const sessionID = props.sessionID
    let disposed = false
    let running = false
    let pending = false
    let midnight: ReturnType<typeof setTimeout>
    setSubagents(undefined)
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
        const childrenPromise = descendants(props.context.client, sessionID)
        const [family, sessionDaily, daily, monthly] = await Promise.allSettled([
          childrenPromise.then((children) => subagentCost(props.context.client, sessionID, children)),
          childrenPromise.then((children) => sessionCostInRange(props.context.client, sessionID, range, children)),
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
        setSubagents(family.status === "fulfilled" ? family.value : undefined)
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

    function scheduleMidnight() {
      midnight = setTimeout(() => {
        setSessionToday(undefined)
        setToday(undefined)
        if (new Date().getDate() === 1) setMonth(undefined)
        void refresh()
        scheduleMidnight()
      }, Math.max(1, dayRange().to - Date.now()))
    }

    const stopUsage = props.context.data.on("session.usage.updated", () => void refresh())
    const stopCreated = props.context.data.on("session.created", () => void refresh())
    const stopDeleted = props.context.data.on("session.deleted", () => void refresh())
    const interval = setInterval(() => void refresh(), 30_000)
    scheduleMidnight()
    void refresh()

    onCleanup(() => {
      disposed = true
      stopUsage()
      stopCreated()
      stopDeleted()
      clearInterval(interval)
      clearTimeout(midnight)
    })
  })

  return (
    <box>
      <text fg={props.context.theme.text.base}><b>Spend</b></text>
      <text fg={props.context.theme.text.muted}>Subagents: {format(subagents())}</text>
      <text fg={props.context.theme.text.muted}>Session today: {format(sessionToday())}</text>
      <text fg={props.context.theme.text.muted}>Today: {format(today())}</text>
      <text fg={props.context.theme.text.muted}>Month: {format(month())}</text>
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
