/** Columns the prompt keeps for its `❯ ` marker and the caret at a line's end. */
const RESERVED = 4

const segmenter = new Intl.Segmenter()

const isWide = (glyph: string): boolean =>
  /\p{Emoji_Presentation}|[\u1100-\u115f\u2e80-\ua4cf\uac00-\ud7a3\uf900-\ufaff\ufe30-\ufe6f\uff00-\uff60\uffe0-\uffe6]/u.test(glyph)

export const widthOf = (text: string): number => {
  let width = 0
  for (const { segment } of segmenter.segment(text)) width += isWide(segment) ? 2 : 1
  return width
}

/** How many rows one line of the draft takes, wrapped at words. */
const rowsOfLine = (line: string, columns: number): number => {
  let rows = 1
  let used = 0
  for (const token of line.split(/(\s+)/)) {
    const width = widthOf(token)
    if (used + width <= columns) {
      used += width
      continue
    }
    if (used > 0 && token.trim() !== '') {
      rows += 1
      used = 0
    }
    used += width
    while (used > columns) {
      rows += 1
      used -= columns
    }
  }
  return rows
}

/** Rows the prompt shows of the draft, and how many it has scrolled away. */
export const measure = (
  text: string,
  viewport: { columns: number; rows: number },
): { rows: number; hidden: number } => {
  const columns = Math.max(1, viewport.columns - RESERVED)
  const total = text.split('\n').reduce((sum, line) => sum + rowsOfLine(line, columns), 0)
  const cap = Math.max(1, Math.floor(viewport.rows / 2) - 5)
  return { rows: Math.min(total, cap), hidden: Math.max(0, total - cap) }
}

/** `text` cut to `columns`, with an ellipsis where it was cut. */
export const fit = (text: string, columns: number): string => {
  if (widthOf(text) <= columns) return text
  let cut = ''
  for (const { segment } of segmenter.segment(text)) {
    if (widthOf(cut + segment) > columns - 1) break
    cut += segment
  }
  return `${cut}…`
}
