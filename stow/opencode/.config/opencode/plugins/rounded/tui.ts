import { BoxRenderable, Yoga } from "@opentui/core"
import type { BorderCharacters } from "@opentui/core"
import { Plugin } from "@opencode/plugin/tui"

/**
 * Draws OpenCode's bar-on-the-left boxes (prompt, messages, questions) as rounded outlines.
 *
 * OpenCode has no setting for this and its own boxes are not part of the plugin API, so an update
 * can change them. The boxes are known by the characters of their border; if those change, the
 * plugin finds nothing and OpenCode looks as it does without it.
 */

/** The bar down the left of a box. */
const BAR = "┃"
/** The end of the bar, on the half-height row that closes the prompt. */
const BAR_END = "╹"

const ROUNDED: BorderCharacters = {
  topLeft: "╭",
  topRight: "╮",
  bottomLeft: "╰",
  bottomRight: "╯",
  horizontal: "─",
  vertical: "│",
  topT: "┬",
  bottomT: "┴",
  leftT: "├",
  rightT: "┤",
  cross: "┼",
}

type Undo = () => void

/**
 * Keeps the background of `box` clear: its border is drawn on it even without a fill, and OpenCode
 * sets it again on hover. Undoing it brings back the last one OpenCode set.
 */
const clearBackground = (box: BoxRenderable): Undo => {
  let latest: BoxRenderable["backgroundColor"] | string | undefined = box.backgroundColor
  box.backgroundColor = "transparent"
  Object.defineProperty(box, "backgroundColor", {
    configurable: true,
    get: () => latest,
    set: (color: typeof latest) => {
      latest = color
    },
  })
  return () => {
    // Uncovers the property of the class.
    delete (box as { backgroundColor?: unknown }).backgroundColor
    box.backgroundColor = latest
  }
}

export default Plugin.define({
  id: "dotfiles.rounded",
  setup(context) {
    const proto = BoxRenderable.prototype
    const original = Object.getOwnPropertyDescriptor(proto, "customBorderChars")
    if (!original?.set || !original.get) return
    const setChars = original.set

    /** How to put back each box that was changed. */
    const changed = new Map<BoxRenderable, Undo>()

    const outline = (box: BoxRenderable, chars: BorderCharacters) => {
      const { border, shouldFill } = box
      // A lone right bar divides panes, or edges the slash list, whose left bar is text in its rows.
      if (!Array.isArray(border) || !border.includes("left")) return
      // A fill would reach past the corners and square them off again.
      const inner = box.getChildren().filter((child) => child instanceof BoxRenderable)
      const undo = inner.map((child): Undo => {
        const fill = child.shouldFill
        const top = child.getPadding(Yoga.Edge.Top).value
        const bottom = child.getPadding(Yoga.Edge.Bottom).value
        child.shouldFill = false
        // The lines take the rows that the padding had.
        if (top === 1) child.paddingTop = 0
        if (bottom === 1) child.paddingBottom = 0
        return () => {
          child.shouldFill = fill
          if (top === 1) child.paddingTop = 1
          if (bottom === 1) child.paddingBottom = 1
        }
      })
      box.border = true
      box.shouldFill = false
      undo.push(clearBackground(box))
      setChars.call(box, ROUNDED)
      changed.set(box, () => {
        undo.forEach((run) => run())
        box.border = border
        box.shouldFill = shouldFill
        setChars.call(box, chars)
      })
      box.once("destroyed", () => changed.delete(box))
    }

    const hide = (box: BoxRenderable) => {
      box.visible = false
      changed.set(box, () => (box.visible = true))
      box.once("destroyed", () => changed.delete(box))
    }

    const apply = (box: BoxRenderable) => {
      if (box.isDestroyed || changed.has(box)) return
      const chars: BorderCharacters | undefined = original.get!.call(box)
      if (chars?.vertical === BAR) outline(box, chars)
      else if (chars?.vertical === BAR_END) hide(box)
    }

    Object.defineProperty(proto, "customBorderChars", {
      ...original,
      set(this: BoxRenderable, chars: BorderCharacters | undefined) {
        // OpenCode sets them again whenever a color of the box changes.
        if (changed.has(this)) return
        setChars.call(this, chars)
        // Its other properties and children are set right after, before the next frame.
        if (chars?.vertical === BAR || chars?.vertical === BAR_END) queueMicrotask(() => apply(this))
      },
    })

    const visit = (node: { getChildren(): unknown[] }) => {
      if (node instanceof BoxRenderable) apply(node)
      for (const child of node.getChildren()) visit(child as typeof node)
    }
    visit(context.renderer.root)

    return () => {
      Object.defineProperty(proto, "customBorderChars", original)
      for (const undo of [...changed.values()]) undo()
      changed.clear()
    }
  },
})
