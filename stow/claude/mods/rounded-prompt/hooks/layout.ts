/** Columns the prompt keeps for its `❯ ` marker and the caret at a line's end. */
const RESERVED = 4

const segmenter = new Intl.Segmenter()

const isWide = (glyph: string): boolean =>
  /\p{Emoji_Presentation}|[\u1100-\u115f\u2e80-\ua4cf\uac00-\ud7a3\uf900-\ufaff\ufe30-\ufe6f\uff00-\uff60\uffe0-\uffe6]/u.test(glyph)

export const widthOf = (text: string): number => {
  if (/^[\x20-\x7e]*$/.test(text)) return text.length
  let width = 0
  for (const { segment } of segmenter.segment(text)) width += isWide(segment) ? 2 : 1
  return width
}

/** Where in one line of the draft each row it takes begins, wrapped at words. */
const rowStarts = (line: string, columns: number): number[] => {
  const starts = [0]
  let used = 0
  let offset = 0
  for (const token of line.split(/(\s+)/)) {
    if (used > 0 && token.trim() !== '' && used + widthOf(token) > columns) {
      starts.push(offset)
      used = 0
    }
    for (const { segment } of segmenter.segment(token)) {
      const width = widthOf(segment)
      if (used + width > columns) {
        starts.push(offset)
        used = 0
      }
      used += width
      offset += segment.length
    }
  }
  return starts
}

/** Rows that the half of the terminal kept for the prompt has to spare. */
const spareRows = (screenRows: number): number => Math.floor(screenRows / 2) - 5

/** Rows the prompt can show however short the terminal is. */
export const PROMPT_MIN_ROWS = 3

/** The most rows a status line takes; it keeps one however short the terminal is. */
export const statusCap = (screenRows: number): number => Math.max(1, spareRows(screenRows))

/** Rows the prompt shows of the draft, and how many are scrolled away above and below them. */
export const measure = (
  draft: { text: string; cursor: number },
  viewport: { columns: number; rows: number },
  statusRows: number,
): { rows: number; above: number; below: number } => {
  const columns = Math.max(1, viewport.columns - RESERVED)
  let total = 0
  let caretRow = 0
  let offset = 0
  for (const line of draft.text.split('\n')) {
    const starts = rowStarts(line, columns)
    if (draft.cursor >= offset) caretRow = total + starts.filter(start => offset + start <= draft.cursor).length - 1
    total += starts.length
    offset += line.length + 1
  }
  // A status line's first row has its own room; the rest take the prompt's.
  const cap = Math.max(PROMPT_MIN_ROWS, spareRows(viewport.rows) - Math.max(0, statusRows - 1))
  const rows = Math.min(total, cap)
  // The prompt keeps the caret in the middle of what it shows, as far as the draft's ends let it.
  const above = Math.min(Math.max(0, caretRow - Math.floor(cap / 2)), total - rows)
  return { rows, above, below: total - rows - above }
}

/** `text` cut to `columns`, with an ellipsis where it was cut. */
export const fit = (text: string, columns: number): string => {
  if (widthOf(text) <= columns) return text
  let cut = ''
  let width = 0
  for (const { segment } of segmenter.segment(text)) {
    width += widthOf(segment)
    if (width > columns - 1) break
    cut += segment
  }
  return `${cut}…`
}

/** `text` as it is written into a line of `length` columns, or nothing where it has no room. */
export const borderLabel = (text: string | undefined, length: number): string =>
  text && length > 20 ? ` ${fit(text, Math.floor(length / 2))} ─` : ''

/** Path components a path keeps. */
const MAX_PARTS = 3

/** The last MAX_PARTS of `path`, or all of it where it has no more. */
export const lastParts = (path: string): string => {
  const parts = path.split('/').filter(part => part !== '')
  return parts.length > MAX_PARTS ? parts.slice(-MAX_PARTS).join('/') : path
}

/** `path` with the home folder as `~`. */
export const tildePath = (path: string, home: string | undefined): string =>
  home && `${path}/`.startsWith(`${home}/`) ? `~${path.slice(home.length)}` : path
