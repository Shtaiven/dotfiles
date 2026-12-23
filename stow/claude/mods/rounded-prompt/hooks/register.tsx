import { atom, read } from 'claude-code'
import type { Color, EngineInterface, Register } from 'claude-code'

import { fit, measure, widthOf } from './layout'
import { readSessionName } from './session-name'

const FALLBACK = { columns: 80, rows: 24 }

/** Columns a line's left end keeps while the draft scrolls, where `─── ↑ 39 more ` is written. */
const labelColumns = (hidden: number): number => `─── ↑ ${hidden} more `.length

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

export const register: Register = on => {
  let draft = ''
  let isShellMode = false
  let sessionName: string | undefined

  on('session.start', async ($, e, next) => {
    const result = await next(e)
    sessionName = await readSessionName($)
    $.ui.invalidate('ui.render')
    return result
  })

  // /rename, /resume and /clear are commands; the status file can land a moment after one.
  on('command.run', async ($, e, next) => {
    const result = await next(e)
    $.clock.after(700, async () => {
      sessionName = await readSessionName($)
      $.ui.invalidate('ui.render')
    })
    return result
  })

  on('prompt.edit', async ($, e, next) => {
    const box = await next(e)
    if (box.text !== draft) {
      draft = box.text
      $.ui.invalidate('ui.render')
    }
    return box
  })

  // History recall, a clear after sending, another plugin's fill.
  on('prompt.change', ($, e, next) => {
    draft = e.text
    $.ui.invalidate('ui.render')
    return next(e)
  })

  // The lines and the left side: the hint row starts two columns in, right under the box.
  on('ui.render', { component: 'PromptHint' }, async ($, e, next) => {
    // Only the hint is told of shell mode, so the right side is asked again.
    if ((e.props.isShellMode ?? false) !== isShellMode) {
      isShellMode = !isShellMode
      $.ui.invalidate('ui.render')
    }
    const hint = await next(e)
    if (e.surface !== 'terminal') return hint
    const { Box, Text } = $.ui.resolve(e)
    const color = await boxColor($, isShellMode)
    const viewport = e.viewport ?? FALLBACK
    const { rows, hidden } = measure(draft, viewport)
    // The prompt's own symbol stands in for the side on the first row, unless it has scrolled away.
    const sides = hidden > 0 ? rows : rows - 1
    const start = hidden > 0 ? labelColumns(hidden) : 1
    const length = Math.max(0, viewport.columns - 1 - start)
    // The box covers the name Claude Code writes in the top line, so it is written again.
    const name = sessionName && length > 20 ? ` ${fit(sessionName, Math.floor(length / 2))} ─` : ''
    const line = (top: number, corner: string, label = '') => [
      <Box position="absolute" top={top} left={-2} width={1} height={1}><Text color={color}>{corner}</Text></Box>,
      length > 0 && (
        <Box position="absolute" top={top} left={start - 2} width={length} height={1}>
          <Text color={color}>{'─'.repeat(Math.max(0, length - widthOf(label))) + label}</Text>
        </Box>
      ),
    ]
    return (
      <Box>
        {hint}
        {line(-2, '╰')}
        {line(-3 - rows, '╭', name)}
        {sides > 0 && (
          <Box position="absolute" top={-2 - sides} left={-2} width={1} height={sides} flexDirection="column">
            {Array.from({ length: sides }, () => <Text color={color}>│</Text>)}
          </Box>
        )}
      </Box>
    )
  })

  // The right side: a cell of no width floats over the box's right edge.
  on('ui.render', { component: 'BesidePrompt' }, async ($, e, next) => {
    if (e.surface !== 'terminal') return next(e)
    const { Box, Text } = $.ui.resolve(e)
    const color = await boxColor($, isShellMode)
    const { rows } = measure(draft, e.viewport ?? FALLBACK)
    return (
      <Box width={0} height={1}>
        <Box position="absolute" bottom={1} right={0} width={1} height={1}><Text color={color}>╯</Text></Box>
        <Box position="absolute" bottom={2 + rows} right={0} width={1} height={1}><Text color={color}>╮</Text></Box>
        <Box position="absolute" bottom={2} right={0} width={1} height={rows} flexDirection="column">
          {Array.from({ length: rows }, () => <Text color={color}>│</Text>)}
        </Box>
      </Box>
    )
  })
}
