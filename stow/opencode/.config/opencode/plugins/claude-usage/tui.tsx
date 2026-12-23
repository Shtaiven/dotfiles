/** @jsxImportSource @opentui/solid */
import { execFile } from "node:child_process"
import { homedir } from "node:os"
import { TextAttributes } from "@opentui/core"
import { Plugin } from "@opencode/plugin/tui"
import type { Context } from "@opencode/plugin/tui"
import { createSignal, For, Match, onCleanup, Switch } from "solid-js"

/**
 * Makes `/usage` show the limits of the Claude plan while a Claude Agent model is selected. With any
 * other model it is OpenCode's own `/usage`, for the limits of OpenCode Console.
 *
 * The numbers are those of Claude Code's `/usage`, which it answers itself without asking a model.
 * They come as text; if its wording changes, the dialog shows that text as it is.
 */

const PROVIDER = "claude-agent"

const BAR_WIDTH = 30

type Limit = { name: string; percent: number; resets?: string }

type Usage = { state: "loading" } | { state: "error" | "text"; text: string } | { state: "limits"; limits: Limit[] }

/** Such as `Current session: 2% used · 54m of 5h · resets Dec 23, 9:20pm (Europe/Berlin)`. */
const LIMIT = /^(?:Current )?(.+?): (\d+(?:\.\d+)?)% used(.*)$/

const parse = (text: string): Usage => {
  const limits = text.split("\n").flatMap((line): Limit[] => {
    const match = LIMIT.exec(line.trim())
    if (!match) return []
    const [, name, percent, rest] = match
    const resets = /resets (.+?)(?: \([^)]*\))?$/.exec(rest)?.[1]
    return [{ name: name[0].toUpperCase() + name.slice(1), percent: Number(percent), resets }]
  })
  return limits.length > 0 ? { state: "limits", limits } : { state: "text", text: text.trim() }
}

const load = (signal: AbortSignal) =>
  new Promise<Usage>((resolve) => {
    const args = ["-p", "/usage", "--output-format", "json", "--no-session-persistence", "--setting-sources", "user"]
    // From home, so that nothing of the project is loaded.
    const child = execFile("claude", args, { cwd: homedir(), signal, timeout: 30_000 }, (error, stdout, stderr) => {
      try {
        const { result, is_error } = JSON.parse(stdout) as { result: string; is_error: boolean }
        resolve(is_error ? { state: "error", text: result } : parse(result))
      } catch {
        const missing = (error as NodeJS.ErrnoException | null)?.code === "ENOENT"
        const text = missing ? "Claude Code is not on your PATH." : stderr.trim() || error?.message || "No answer from Claude Code."
        resolve({ state: "error", text })
      }
    })
    child.stdin?.end()
  })

function UsageDialog(props: { context: Context }) {
  const theme = props.context.theme
  const [usage, setUsage] = createSignal<Usage>({ state: "loading" })
  const abort = new AbortController()
  onCleanup(() => abort.abort())
  void load(abort.signal).then((next) => abort.signal.aborted || setUsage(next))

  const limits = () => {
    const value = usage()
    return value.state === "limits" ? value.limits : undefined
  }
  const text = () => {
    const value = usage()
    return value.state === "text" || value.state === "error" ? value : undefined
  }
  const color = (percent: number) => {
    if (percent >= 90) return theme.text.feedback.error.base
    if (percent >= 70) return theme.text.feedback.warning.base
    return theme.text.feedback.success.base
  }
  const filled = (percent: number) => Math.min(BAR_WIDTH, Math.ceil((percent / 100) * BAR_WIDTH))

  return (
    <box paddingLeft={3} paddingRight={3} paddingBottom={1} gap={1}>
      <box flexDirection="row" justifyContent="space-between">
        <text fg={theme.text.base} attributes={TextAttributes.BOLD}>
          Claude usage
        </text>
        <text fg={theme.text.muted} onMouseUp={() => props.context.ui.dialog.clear()}>
          esc
        </text>
      </box>
      <Switch fallback={<text fg={theme.text.muted}>Loading…</text>}>
        <Match when={limits()}>
          {(items) => (
            <For each={items()}>
              {(limit) => (
                <box>
                  <box flexDirection="row" justifyContent="space-between">
                    <text fg={theme.text.base}>{limit.name}</text>
                    <text fg={theme.text.muted}>{limit.resets ? `resets ${limit.resets}` : ""}</text>
                  </box>
                  <text wrapMode="none">
                    <span style={{ fg: color(limit.percent) }}>{"━".repeat(filled(limit.percent))}</span>
                    <span style={{ fg: theme.border.base }}>{"━".repeat(BAR_WIDTH - filled(limit.percent))}</span>
                    <span style={{ fg: theme.text.base }}>{` ${limit.percent}% used`}</span>
                  </text>
                </box>
              )}
            </For>
          )}
        </Match>
        <Match when={text()}>
          {(value) => (
            <text fg={value().state === "error" ? theme.text.feedback.error.base : theme.text.base} wrapMode="word">
              {value().text}
            </text>
          )}
        </Match>
      </Switch>
    </box>
  )
}

export default Plugin.define({
  id: "dotfiles.claude-usage",
  setup(context) {
    context.keymap.layer(() => ({
      mode: "global",
      // Over OpenCode's own command of the same ID, which is back once this one is disabled.
      priority: 10,
      enabled: context.ui.model.current()?.providerID === PROVIDER,
      commands: [
        {
          id: "usage.show",
          title: "View Claude usage",
          group: "Agent",
          palette: true,
          slash: { name: "usage" },
          run: () => context.ui.dialog.show(() => <UsageDialog context={context} />),
        },
      ],
    }))
  },
})
