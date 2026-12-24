/** @jsxImportSource @opentui/solid */
import { execFile } from "node:child_process"
import { homedir } from "node:os"
import { basename, dirname, resolve } from "node:path"
import { Plugin } from "@opencode/plugin/tui"
import type { Context } from "@opencode/plugin/tui"
import { createEffect, createMemo, createSignal, on, onCleanup, Show } from "solid-js"

/**
 * Shows the open merge request (GitLab) or pull request (GitHub) of the current branch under the
 * prompt, as Claude Code does: `MR !12` or `PR #12`. It is a link, which OpenCode opens on a click.
 *
 * The branch is that of the repo the session last edited a file or ran a shell command in, or else of
 * the session's directory. A repo other than that of the session's directory is named: `my_repo !12`.
 *
 * Green is ready to merge or approved, red has conflicts or requested changes, gray is a draft and
 * yellow is anything else. The host is that of the remote the branch tracks, or else of `origin`. It
 * is asked with `glab` or `gh`, and only if that is signed in to it; without either nothing is shown.
 */

const REFRESH_MS = 60_000

/** Commands that can change what is shown. */
const CHANGES = /\bgit\b[^\n]*\b(?:push|checkout|switch)\b|\bgh pr\b|\bglab mr\b/

type State = "ready" | "blocked" | "draft" | "pending"
type Request = { kind: "MR" | "PR"; number: string; repo: string; url: string; state: State }
type Remote = { host: string; path: string }
type ToolCall = { name: string; input: Record<string, unknown>; created: number }

/** A `cd` that a shell command starts with, its target quoted or not. */
const LEADING_CD = /^\s*cd\s+(?:"([^"]+)"|'([^']+)'|([^\s;&|]+))/

const run = (command: string, args: string[], cwd: string) =>
  new Promise<string>((resolve, reject) => {
    const env = { ...process.env, GH_PROMPT_DISABLED: "1", NO_PROMPT: "1" }
    const child = execFile(command, args, { cwd, env, timeout: 15_000 }, (error, stdout) =>
      error ? reject(error) : resolve(stdout.trim()),
    )
    child.stdin?.end()
  })

const resolvePath = (base: string, path: string) => resolve(base, path.replace(/^~(?=\/|$)/, homedir()))

/** The directory a tool call worked in. Only edits and shell commands count, not reads. */
const workedIn = ({ name, input }: ToolCall, sessionDirectory: string): string | undefined => {
  if (name === "edit" || name === "write") {
    return typeof input.path === "string" ? dirname(resolvePath(sessionDirectory, input.path)) : undefined
  }
  if (name !== "shell") return
  const start = resolvePath(sessionDirectory, typeof input.workdir === "string" ? input.workdir : ".")
  const cd = LEADING_CD.exec(String(input.command ?? ""))
  return cd ? resolvePath(start, cd[1] ?? cd[2] ?? cd[3]) : start
}

/** The tool calls that ran, from new to old. */
const toolCalls = (messages: readonly any[]): ToolCall[] =>
  messages
    .filter((message) => message.type === "assistant")
    .flatMap((message) => message.content)
    .filter((part) => part.type === "tool" && (part.state.status === "running" || part.state.status === "completed"))
    .map((part) => ({ name: part.name, input: part.state.input, created: part.time.created }))
    .sort((left, right) => right.created - left.created)

const repoRoot = (directory: string) =>
  run("git", ["rev-parse", "--show-toplevel"], directory).catch(() => undefined)

const firstRepoRoot = async (directories: string[]) => {
  for (const directory of directories) {
    const root = await repoRoot(directory)
    if (root) return root
  }
}

/** Takes `git@host:group/repo.git` as well as `ssh://` and `https://` URLs. */
const parseRemote = (url: string): Remote | undefined => {
  const match = /^(?:\w+:\/\/)?(?:[^@/]+@)?([^:/]+)(?::\d+(?=\/))?[:/]\/?(.+?)(?:\.git)?\/?$/.exec(url)
  return match ? { host: match[1], path: match[2] } : undefined
}

/** The tools that are signed in to a host. */
const tools = new Map<string, "gh" | "glab">([["github.com", "gh"]])
const toolFor = async (host: string, cwd: string) => {
  const known = tools.get(host)
  if (known) return known
  for (const tool of ["glab", "gh"] as const) {
    const signedIn = await run(tool, ["auth", "status", "--hostname", host], cwd).then(
      () => true,
      () => false,
    )
    if (!signedIn) continue
    tools.set(host, tool)
    return tool
  }
}

const fromGitHub = async (remote: Remote, cwd: string): Promise<Request | undefined> => {
  const pr = JSON.parse(await run("gh", ["pr", "view", "--json", "number,url,state,isDraft,reviewDecision"], cwd))
  if (pr.state !== "OPEN") return
  const reviews: Record<string, State> = { APPROVED: "ready", CHANGES_REQUESTED: "blocked" }
  return {
    kind: "PR",
    number: `#${pr.number}`,
    repo: basename(remote.path),
    url: pr.url,
    state: pr.isDraft ? "draft" : (reviews[pr.reviewDecision] ?? "pending"),
  }
}

const fromGitLab = async (remote: Remote, branch: string, cwd: string): Promise<Request | undefined> => {
  const path = `projects/${encodeURIComponent(remote.path)}/merge_requests?state=opened&source_branch=${encodeURIComponent(branch)}`
  const found = JSON.parse(await run("glab", ["api", "--hostname", remote.host, path], cwd)) as any[]
  // Forks can have a branch of the same name.
  const mr = found.find((item) => item.source_project_id === item.project_id)
  if (!mr) return
  const statuses: Record<string, State> = { mergeable: "ready", conflict: "blocked", requested_changes: "blocked" }
  return {
    kind: "MR",
    number: `!${mr.iid}`,
    repo: basename(remote.path),
    url: mr.web_url,
    state: mr.draft ? "draft" : (statuses[mr.detailed_merge_status] ?? "pending"),
  }
}

/** Fails as well if there is none, as `gh` does. */
const find = async (cwd: string) => {
  const branch = await run("git", ["branch", "--show-current"], cwd)
  if (!branch) return
  const tracked = await run("git", ["for-each-ref", "--format=%(upstream:remotename)", `refs/heads/${branch}`], cwd)
  const remote = parseRemote(await run("git", ["remote", "get-url", tracked || "origin"], cwd))
  if (!remote) return
  const tool = await toolFor(remote.host, cwd)
  if (tool === "gh") return fromGitHub(remote, cwd)
  if (tool === "glab") return fromGitLab(remote, branch, cwd)
}

function Badge(props: { context: Context; sessionID?: string; changed: () => number }) {
  const { data } = props.context
  const theme = props.context.theme
  const [request, setRequest] = createSignal<Request>()
  const [hovered, setHovered] = createSignal(false)

  const location = () =>
    (props.sessionID ? data.session.get(props.sessionID)?.location : props.context.location) ?? data.location.default()
  const directory = createMemo(() => location().directory)
  const branch = createMemo(() => data.location.vcs.info(location())?.branch.current)

  /** Where the session worked, from new to old, and last its own directory. */
  const directories = createMemo(
    () => {
      const messages = props.sessionID ? (data.session.message.list(props.sessionID) ?? []) : []
      const worked = toolCalls(messages).map((call) => workedIn(call, directory()))
      return [...new Set([...worked, directory()])].filter((path) => path !== undefined)
    },
    undefined,
    { equals: (before, after) => before?.join("\n") === after.join("\n") },
  )
  const [root, setRoot] = createSignal<string>()
  const [ownRoot, setOwnRoot] = createSignal<string>()
  let latestLookup = 0
  createEffect(
    on(directories, async (paths) => {
      const id = ++latestLookup
      const [worked, own] = await Promise.all([firstRepoRoot(paths), repoRoot(directory())])
      if (id !== latestLookup) return
      setOwnRoot(own)
      setRoot(worked)
    }),
  )
  const label = (value: Request) => `${root() === ownRoot() ? value.kind : value.repo} ${value.number}`

  let latest = 0
  const refresh = () => {
    const id = ++latest
    const cwd = root()
    if (!cwd) return setRequest(undefined)
    void find(cwd)
      .catch(() => undefined)
      .then((next) => id === latest && setRequest(next))
  }
  createEffect(
    on([root, branch], () => {
      setRequest(undefined)
      refresh()
    }),
  )
  createEffect(on(props.changed, refresh, { defer: true }))
  const timer = setInterval(refresh, REFRESH_MS)
  onCleanup(() => {
    latest++
    latestLookup++
    clearInterval(timer)
  })

  const color = (state: State) => {
    if (state === "ready") return theme.text.feedback.success.base
    if (state === "blocked") return theme.text.feedback.error.base
    if (state === "draft") return theme.text.muted
    return theme.text.feedback.warning.base
  }

  return (
    <Show when={request()}>
      {(value) => (
        <text
          fg={hovered() ? theme.text.base : color(value().state)}
          wrapMode="none"
          flexShrink={0}
          onMouseOver={() => setHovered(true)}
          onMouseOut={() => setHovered(false)}
        >
          <a href={value().url}>{label(value())}</a>
        </text>
      )}
    </Show>
  )
}

export default Plugin.define({
  id: "dotfiles.merge-request",
  setup(context) {
    const [changed, setChanged] = createSignal(0)
    /** The running tool calls that can change what is shown. */
    const calls = new Set<string>()
    const settle = (event: { data: { id: string } }) => {
      if (calls.delete(event.data.id)) setChanged((count) => count + 1)
    }
    const stops = [
      context.data.on("session.tool.called", (event) => {
        if (CHANGES.test(JSON.stringify(event.data.input))) calls.add(event.data.id)
      }),
      context.data.on("session.tool.success", settle),
      context.data.on("session.tool.failed", settle),
    ]
    context.ui.slot({
      append: "prompt.footer.file",
      render: (input) => <Badge context={context} sessionID={input.sessionID} changed={changed} />,
    })
    return () => stops.forEach((stop) => stop())
  },
})
