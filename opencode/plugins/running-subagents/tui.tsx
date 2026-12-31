import { Plugin } from "@opencode/plugin/tui"
import { createEffect, createSignal, For, onCleanup, Show } from "solid-js"
import { activeSubagents } from "./active.mjs"

type Subagent = { id: string; title?: string; agent?: string }

function RunningSubagents(props: { context: Plugin.Context; sessionID: string }) {
  const [agents, setAgents] = createSignal<Subagent[]>([])
  const [unavailable, setUnavailable] = createSignal(false)

  createEffect(() => {
    const sessionID = props.sessionID
    let disposed = false
    let running = false
    let pending = false
    setAgents([])
    setUnavailable(false)

    async function refresh() {
      if (running) {
        pending = true
        return
      }
      running = true
      do {
        pending = false
        try {
          const result = await activeSubagents(props.context.client, sessionID)
          if (disposed) return
          setAgents(result)
          setUnavailable(false)
        } catch {
          if (disposed) return
          setAgents([])
          setUnavailable(true)
        }
      } while (pending && !disposed)
      running = false
    }

    const events = ["session.created", "session.deleted", "session.renamed", "session.execution.started", "session.execution.succeeded", "session.execution.failed", "session.execution.interrupted"] as const
    const stop = events.map((event) => props.context.data.on(event, () => void refresh()))
    const interval = setInterval(() => void refresh(), 5_000)
    void refresh()
    onCleanup(() => {
      disposed = true
      for (const unsubscribe of stop) unsubscribe()
      clearInterval(interval)
    })
  })

  return (
    <Show when={unavailable() || agents().length > 0}>
      <box>
        <text fg={props.context.theme.text.base}><b>Running subagents</b></text>
        <Show when={unavailable()} fallback={
          <For each={agents()}>{(agent) => (
            <text fg={props.context.theme.text.muted}>• {agent.title || agent.agent || agent.id}</text>
          )}</For>
        }>
          <text fg={props.context.theme.text.muted}>Unavailable</text>
        </Show>
      </box>
    </Show>
  )
}

export default Plugin.define({
  id: "local.running-subagents.tui",
  setup(context) {
    return context.ui.slot({
      append: "sidebar.content",
      render: (props) => <RunningSubagents context={context} sessionID={props.sessionID} />,
    })
  },
})
