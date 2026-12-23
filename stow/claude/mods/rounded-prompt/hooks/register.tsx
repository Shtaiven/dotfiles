import { atom, read } from 'claude-code'
import type { Color, EngineInterface, Register } from 'claude-code'

import { readFolder } from './folder'
import { PROMPT_MIN_ROWS, borderLabel, measure, statusCap, widthOf } from './layout'
import { readSessionName } from './session-name'

const FALLBACK = { columns: 80, rows: 24 }

/** Columns the rows under the prompt leave free, two at each side. */
const FOOTER_MARGIN = 4

/** What a line says at its left end of the rows scrolled away past it, as Claude Code writes it. */
const moreLabel = (arrow: string, hidden: number): string => (hidden > 0 ? `── ${arrow} ${hidden} more ` : '')

/** The box's color in each permission mode, as the footer colors its name. */
const MODE_COLORS: Readonly<Record<string, Color>> = {
  acceptEdits: 'autoAccept',
  plan: 'planMode',
  auto: 'warning',
  bypassPermissions: 'error',
  dontAsk: 'error',
}

/** The engine's own value; a drawing that reads it is drawn again as it changes. */
const permissionMode = atom({ plugin: 'engine', key: 'mode' } as const, 'default')

/** Undefined, in the default mode, is the terminal's own text color. */
const boxColor = async ($: EngineInterface, isShellMode: boolean): Promise<Color | undefined> =>
  isShellMode ? 'bashBorder' : MODE_COLORS[await read($, permissionMode)]

type Labels = { sessionName?: string; folder?: string }

/** What the box's lines have written in them. */
const readLabels = async ($: EngineInterface, cwd: string): Promise<Labels> => {
  const [sessionName, folder] = await Promise.all([readSessionName($), readFolder($, cwd)])
  return { sessionName, folder }
}

export const register: Register = on => {
  let draft = { text: '', cursor: 0 }
  /** The prompt's width, which a docked pane does not narrow as it does the viewport. */
  let columns: number | undefined
  /** Rows of the status line, between the prompt and the hint. */
  let statusRows = 0
  /** Whether the box would change with the terminal's height, which nothing tells a mod of. */
  let isHeightBound = false
  let labels: Labels = {}
  let reads = 0

  /** Keeps what a read of the labels found, unless a later one has begun since. */
  const keepLabels = async (reading: Promise<Labels>): Promise<void> => {
    const turn = ++reads
    const found = await reading
    if (turn === reads) labels = found
  }

  on('session.start', async ($, e, next) => {
    const result = await next(e)
    // Off the chain: the session does not wait for git to start.
    $.clock.after(0, async () => {
      // A reload of the mod can find a draft already in the prompt.
      draft = await $.prompt.read()
      $.ui.invalidate('ui.render')
      await keepLabels(readLabels($, await $.session.cwd()))
      $.ui.invalidate('ui.render')
    })
    $.clock.every(1000, () => {
      if (isHeightBound) $.ui.invalidate('ui.render')
    })
    return result
  })

  // /rename, /resume and /clear are commands; the status file can land a moment after one.
  on('command.run', async ($, e, next) => {
    const result = await next(e)
    $.clock.after(700, async () => {
      await keepLabels(readLabels($, await $.session.cwd()))
      $.ui.invalidate('ui.render')
    })
    return result
  })

  on('classic.CwdChanged', async ($, e, next) => {
    const result = await next(e)
    // A subagent's directory is its own.
    if (e.agent_id !== undefined) return result
    await keepLabels(readLabels($, e.new_cwd))
    $.ui.invalidate('ui.render')
    return result
  })

  on('prompt.edit', async ($, e, next) => {
    const box = await next(e)
    if (box.text !== draft.text || box.cursor !== draft.cursor) {
      draft = { text: box.text, cursor: box.cursor }
      $.ui.invalidate('ui.render')
    }
    return box
  })

  // History recall, a clear after sending, another plugin's fill.
  on('prompt.change', ($, e, next) => {
    draft = { text: e.text, cursor: e.cursor }
    $.ui.invalidate('ui.render')
    return next(e)
  })

  // Nothing can be drawn past the status line's own rows, but it knows what the hint row is not told.
  on('ui.render', { component: 'StatusLine' }, ($, e, next) => {
    const width = e.props.columns + FOOTER_MARGIN
    const rows = e.props.text === null ? 0 : e.props.text.split('\n').length
    if (width !== columns || rows !== statusRows) {
      columns = width
      statusRows = rows
      $.ui.invalidate('ui.render')
    }
    return next(e)
  })

  // The whole box: the hint row starts two columns in, under it and the status line, whatever is listed further down.
  on('ui.render', { component: 'PromptHint' }, async ($, e, next) => {
    const hint = await next(e)
    if (e.surface !== 'terminal') return hint
    const { Box, Text } = $.ui.resolve(e)
    const color = await boxColor($, e.props.isShellMode ?? false)
    const screen = e.viewport ?? FALLBACK
    const viewport = { columns: columns ?? screen.columns, rows: screen.rows }
    const status = Math.min(statusRows, statusCap(viewport.rows))
    /** The row of the bottom line, from the hint's. */
    const bottom = -2 - status
    const { rows, above, below } = measure(draft, viewport, status)
    isHeightBound = rows > PROMPT_MIN_ROWS || above + below > 0 || statusRows > 1
    // The prompt's own symbol stands in for the side on the first row, unless it has scrolled away.
    const sides = above > 0 ? rows : rows - 1
    const length = Math.max(0, viewport.columns - 2)
    const line = (top: number, corner: string, more: string, text: string | undefined) => {
      const room = Math.max(0, length - widthOf(more))
      const label = borderLabel(text, room)
      return (
        <Box position="absolute" top={top} left={-2} width={length + 1} height={1}>
          <Text color={color}>{corner + more + '─'.repeat(Math.max(0, room - widthOf(label))) + label}</Text>
        </Box>
      )
    }
    return (
      <Box>
        {hint}
        {line(bottom, '╰', moreLabel('↓', below), labels.folder)}
        {/* The box covers what Claude Code writes in its lines, so it is written again. */}
        {line(bottom - 1 - rows, '╭', moreLabel('↑', above), labels.sessionName)}
        <Box position="absolute" top={bottom - 1 - rows} left={viewport.columns - 3} width={1} height={rows + 2} flexDirection="column">
          {['╮', ...Array.from({ length: rows }, () => '│'), '╯'].map(cell => <Text color={color}>{cell}</Text>)}
        </Box>
        {sides > 0 && (
          <Box position="absolute" top={bottom - sides} left={-2} width={1} height={sides} flexDirection="column">
            {Array.from({ length: sides }, () => <Text color={color}>│</Text>)}
          </Box>
        )}
      </Box>
    )
  })
}
