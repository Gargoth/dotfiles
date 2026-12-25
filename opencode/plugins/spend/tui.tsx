import { Plugin } from "@opencode/plugin/tui"
import { For, createEffect, createMemo, createSignal, onCleanup } from "solid-js"
import { spendSections } from "./format.mjs"
import { createSpendController } from "./state.mjs"

function Spend(props: { context: Plugin.Context; sessionID: string }) {
  const selectedModel = createMemo(() => props.context.ui.model.current())
  const controller = createSpendController({
    client: props.context.client,
    goPlan: props.context.options?.goPlan,
  })
  const initialModel = selectedModel()
  controller.configure({
    goMode: initialModel?.providerID === "opencode-go",
    sessionID: props.sessionID,
    model: initialModel,
  })
  const [state, setState] = createSignal(controller.getSnapshot())
  const unsubscribe = controller.subscribe(setState)

  createEffect(() => {
    const model = selectedModel()
    controller.configure({
      goMode: model?.providerID === "opencode-go",
      sessionID: props.sessionID,
      model,
    })
  })

  const stopUsage = props.context.data.on("session.usage.updated", () => controller.notifyUsageUpdated())
  const stopCreated = props.context.data.on("session.created", () => controller.notifySessionsChanged())
  const stopDeleted = props.context.data.on("session.deleted", () => controller.notifySessionsChanged())

  onCleanup(() => {
    unsubscribe()
    stopUsage()
    stopCreated()
    stopDeleted()
    controller.dispose()
  })

  const sections = () => spendSections(state())

  return (
    <box>
      <For each={sections()}>
        {(section) => (
          <box marginTop={section.gapBefore ? 1 : 0}>
            <text fg={props.context.theme.text.base}><b>{section.heading}</b></text>
            <For each={section.lines}>
              {(line) => <text fg={props.context.theme.text.muted}>{line}</text>}
            </For>
          </box>
        )}
      </For>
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
