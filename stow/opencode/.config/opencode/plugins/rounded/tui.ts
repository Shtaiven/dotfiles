import {
  BoxRenderable,
  EmbeddedTerminalRenderable,
  RGBA,
  ScrollBoxRenderable,
  TextRenderable,
  Yoga,
} from "@opentui/core"
import type { BorderCharacters, Renderable } from "@opentui/core"
import { Plugin } from "@opencode/plugin/tui"
import { getComponentCatalogue } from "@opentui/solid"

/**
 * Draws OpenCode's bar-on-the-left boxes (prompt, messages, questions, toasts), its dialogs, sidebar
 * and the list over the prompt as rounded outlines.
 * The empty row under a session is left out. The squares of its working animation become dots, and its terminal pane gets the colors of Ghostty.
 *
 * OpenCode has no setting for this and its own boxes are not part of the plugin API, so an update
 * can change them. The boxes are known by the characters of their border, dialogs by the color of
 * their backdrop, the sidebar by what is in it; if those change, the plugin finds nothing
 * and OpenCode looks as it does without it.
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

type Color = BoxRenderable["backgroundColor"]

/**
 * Keeps `key` of `box` at `value`, as OpenCode sets some again on hover or with any other change.
 * Undoing it brings back the last one OpenCode set.
 */
const pin = <K extends "backgroundColor" | "border">(
  box: BoxRenderable,
  key: K,
  value: BoxRenderable[K] | string,
): Undo => {
  let latest: unknown = box[key]
  Reflect.set(box, key, value)
  Object.defineProperty(box, key, {
    configurable: true,
    get: () => latest,
    set: (next: unknown) => {
      latest = next
    },
  })
  return () => {
    // Uncovers the property of the class.
    Reflect.deleteProperty(box, key)
    Reflect.set(box, key, latest)
  }
}

const isBox = (node: unknown): node is BoxRenderable => node instanceof BoxRenderable

const floats = (box: BoxRenderable) => box.getPositionType() === Yoga.PositionType.Absolute

/** The list of commands and files over the prompt, by its layer. */
const isList = (box: BoxRenderable) => floats(box) && box.zIndex === 100

/** How much a dialog's backdrop darkens what is behind it, of 255. */
const BACKDROP = 150

/** The squares of the working animation, and the dots in their place. */
const DOTS: Record<string, string> = { "■": "●", "⬝": "·" }
const dotted = (frames: string[]) => frames.map((frame) => frame.replace(/[■⬝]/g, (square) => DOTS[square]))

/** Whether `node` is one of OpenCode's `kind`; some nodes have no id. */
const isKind = (node: { id?: string } | undefined, kind: string) => node?.id?.startsWith(kind) ?? false

/** The descriptor of `key`, which can be of a class that `proto` extends. */
const findProperty = (proto: object | null, key: string): PropertyDescriptor | undefined =>
  proto ? (Object.getOwnPropertyDescriptor(proto, key) ?? findProperty(Object.getPrototypeOf(proto), key)) : undefined

/** The sidebar holds a title, what scrolls and a footer. */
const isSidebar = (box: BoxRenderable) => {
  const [head, body, foot, ...rest] = box.getChildren()
  return (
    rest.length === 0 &&
    isBox(foot) &&
    body instanceof ScrollBoxRenderable &&
    isBox(head) &&
    isKind(head.getChildren()[0], "title_shimmer")
  )
}

/** The column of a session's messages and prompt, which ends in an empty row. */
const isSession = (box: BoxRenderable) =>
  box.parent?.parent?.id === "session-pane" &&
  box.parent.getChildren()[0] === box &&
  box.getPadding(Yoga.Edge.Bottom).value === 1

/** The bar of a list's row, whose text is only filled in when it is first drawn. */
const isBar = (node: unknown): node is TextRenderable =>
  node instanceof TextRenderable && (node.plainText === BAR || node.plainText === "")

/** Ghostty's black, the only one of its colors that the theme has no hue for. */
const BLACK = "#5a524c"

/** What OpenCode writes to a terminal to set its 16 colors, its text and its background. */
const PALETTE = /^(?:\x1b\]4;\d+;#[0-9a-f]{6}\x1b\\){16}\x1b\]10;#[0-9a-f]{6}\x1b\\\x1b\]11;#[0-9a-f]{6}\x1b\\$/
const isPalette = (data: Uint8Array) => data.length < 512 && PALETTE.test(Buffer.from(data).toString("latin1"))

const isBackdrop = (color: unknown): boolean => {
  if (!(color instanceof RGBA)) return false
  const [r, g, b, a] = color.toInts()
  return r + g + b === 0 && a === BACKDROP
}

export default Plugin.define({
  id: "dotfiles.rounded",
  setup(context) {
    const proto = BoxRenderable.prototype
    const original = Object.getOwnPropertyDescriptor(proto, "customBorderChars")
    if (!original?.set || !original.get) return
    const setChars = original.set
    const background = Object.getOwnPropertyDescriptor(proto, "backgroundColor")
    if (!background?.set) return
    const setBackground = background.set

    /** How to put back each box that was changed. */
    const changed = new Map<BoxRenderable, Undo>()
    /** The lists over prompts; their rows come and go. */
    const lists = new Set<BoxRenderable>()

    /** The bars of rows in dialogs. */
    const bars = new Set<TextRenderable>()
    /** The colors OpenCode gave each terminal. */
    const terminals = new Map<EmbeddedTerminalRenderable, Uint8Array | undefined>()

    const keep = (box: BoxRenderable, undo: Undo) => {
      changed.set(box, undo)
      box.once("destroyed", () => {
        changed.delete(box)
        lists.delete(box)
      })
    }

    const outline = (box: BoxRenderable, chars: BorderCharacters) => {
      const { border, shouldFill } = box
      // A lone right bar divides panes.
      if (!Array.isArray(border) || !border.includes("left")) return
      // A fill would reach past the corners and square them off again.
      const inner = box.getChildren().filter(isBox)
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
      // What floats has to hide the text under it.
      box.shouldFill = floats(box)
      undo.push(pin(box, "backgroundColor", floats(box) ? context.theme.background.base : "transparent"))
      setChars.call(box, ROUNDED)
      keep(box, () => {
        undo.forEach((run) => run())
        box.border = border
        box.shouldFill = shouldFill
        setChars.call(box, chars)
      })
    }

    const outlineDialog = (backdrop: BoxRenderable) => {
      const dialog = backdrop.getChildren().find(isBox)
      if (!dialog || dialog.isDestroyed || changed.has(dialog) || !floats(backdrop)) return
      const top = dialog.getPadding(Yoga.Edge.Top).value
      // The darkened color around it, so that nothing shows outside the corners.
      const [r, g, b] = context.theme.background.base.toInts()
      const [red, green, blue] = [r, g, b].map((part) => Math.round(part * (1 - BACKDROP / 255)))
      const undo = pin(dialog, "backgroundColor", RGBA.fromInts(red, green, blue, 255))
      dialog.border = true
      dialog.borderColor = context.theme.border.base
      setChars.call(dialog, ROUNDED)
      if (top === 1) dialog.paddingTop = 0
      keep(dialog, () => {
        undo()
        dialog.border = false
        if (top === 1) dialog.paddingTop = 1
      })
    }

    const outlineSidebar = (box: BoxRenderable) => {
      const sides = [Yoga.Edge.Top, Yoga.Edge.Right, Yoga.Edge.Bottom, Yoga.Edge.Left] as const
      const [top, right, bottom, left] = sides.map((edge) => box.getPadding(edge).value)
      const pad = (by: number) => {
        // The lines take a cell of the padding at each side.
        box.paddingTop = Math.max(0, top - by)
        box.paddingRight = Math.max(0, right - by)
        box.paddingBottom = Math.max(0, bottom - by)
        box.paddingLeft = Math.max(0, left - by)
      }
      const undo = pin(box, "backgroundColor", context.theme.background.base)
      box.border = true
      box.borderColor = context.theme.border.base
      setChars.call(box, ROUNDED)
      pad(1)
      keep(box, () => {
        undo()
        box.border = false
        pad(0)
      })
    }

    /** What is known by its contents, which are there once it gets its background. */
    const applyFilled = (box: BoxRenderable) => {
      if (box.isDestroyed || changed.has(box)) return
      if (isSidebar(box)) outlineSidebar(box)
    }

    /** Open at the bottom, where it rests on the prompt's own box. */
    const outlineList = (box: BoxRenderable) => {
      const { shouldFill, translateY, customBorderChars } = box
      const undo = [
        pin(box, "backgroundColor", context.theme.background.base),
        pin(box, "border", ["top", "left", "right"]),
      ]
      box.shouldFill = true
      // OpenCode places it by the height of its rows alone.
      box.translateY = translateY - 1
      setChars.call(box, ROUNDED)
      lists.add(box)
      eachRow(box, plainRow)
      keep(box, () => {
        undo.forEach((run) => run())
        box.shouldFill = shouldFill
        box.translateY = translateY
        setChars.call(box, customBorderChars)
        eachRow(box, (bar, row) => {
          bar.visible = true
          row.shouldFill = true
        })
      })
    }

    /** Calls `visit` with the bar and the content of each row of a list. */
    const eachRow = (node: Renderable, visit: (bar: Renderable, row: BoxRenderable) => void) => {
      for (const child of node.getChildren() as Renderable[]) {
        const [bar, row] = child.getChildren()
        if (isBar(bar) && isBox(row)) visit(bar, row)
        else eachRow(child, visit)
      }
    }

    /** The box's own line replaces the bar, and its background that of all but the selected row. */
    const plainRow = (bar: Renderable, row: BoxRenderable) => {
      bar.visible = false
      row.shouldFill = !row.backgroundColor.equals(context.theme.background.raised.high)
    }

    /** In a dialog the selected row's bar becomes a part of its fill, which so starts at the line. */
    const fillBar = (row: BoxRenderable) => {
      if (row.isDestroyed) return
      const [bar, content, ...rest] = row.parent?.getChildren() ?? []
      if (content !== row || rest.length > 0 || !(bar instanceof TextRenderable) || bar.width > 1) return
      for (let node = row.parent; node; node = node.parent) {
        if (!isBox(node) || !isBackdrop(node.backgroundColor)) continue
        if (!bars.has(bar)) bar.once("destroyed", () => bars.delete(bar))
        bars.add(bar)
        bar.bg = row.backgroundColor
        return
      }
    }

    /** The theme's colors in the order of a terminal. OpenCode takes orange for blue, as ours is closer to cyan. */
    const palette = () => {
      const { hue, text, background } = context.theme
      const hex = (color: RGBA) => `#${color.toInts().slice(0, 3).map((part) => part.toString(16).padStart(2, "0")).join("")}`
      const hues = [hue.red, hue.green, hue.yellow, hue.blue, hue.purple, hue.cyan].map((shades) => hex(shades[200]))
      const half = [BLACK, ...hues, hex(text.base)]
      const colors = [...half, ...half].map((color, index) => `\x1b]4;${index};${color}\x1b\\`)
      return Buffer.from([...colors, `\x1b]10;${hex(text.base)}\x1b\\`, `\x1b]11;${hex(background.base)}\x1b\\`].join(""))
    }

    const outlineTerminal = (terminal: EmbeddedTerminalRenderable) => {
      const box = terminal.parent
      const pane = box?.parent
      if (terminal.isDestroyed || !isBox(box) || !isBox(pane) || changed.has(box)) return
      const undo = pin(box, "backgroundColor", context.theme.background.base)
      const { customBorderChars } = pane
      const clear = () => {
        if (pane.isDestroyed) return
        pane.border = false
        setChars.call(pane, customBorderChars)
      }
      // Around the box, from whose size OpenCode takes the rows and columns.
      pane.border = true
      pane.borderColor = context.theme.border.base
      setChars.call(pane, ROUNDED)
      // The pane stays when something else is shown in it.
      box.once("destroyed", clear)
      keep(box, () => {
        box.off("destroyed", clear)
        undo()
        clear()
      })
    }

    /** Rows get their background as they are added and as the selection moves. */
    const applyRow = (row: BoxRenderable) => {
      if (row.isDestroyed) return
      const [bar, content] = row.parent?.getChildren() ?? []
      if (content !== row || !isBar(bar)) return
      for (let node = row.parent; node; node = node.parent) {
        if (isBox(node) && lists.has(node)) return plainRow(bar, row)
      }
    }

    const closeGap = (box: BoxRenderable) => {
      if (box.isDestroyed || changed.has(box) || !isSession(box)) return
      box.paddingBottom = 0
      keep(box, () => (box.paddingBottom = 1))
    }

    const hide = (box: BoxRenderable) => {
      box.visible = false
      keep(box, () => (box.visible = true))
    }

    const apply = (box: BoxRenderable) => {
      if (box.isDestroyed || changed.has(box)) return
      const chars: BorderCharacters | undefined = original.get!.call(box)
      if (chars?.vertical === BAR && isList(box)) outlineList(box)
      else if (chars?.vertical === BAR) outline(box, chars)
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

    Object.defineProperty(proto, "backgroundColor", {
      ...background,
      set(this: BoxRenderable, color: Color | string | undefined) {
        setBackground.call(this, color)
        if (isBackdrop(color)) queueMicrotask(() => this.isDestroyed || outlineDialog(this))
        else if (!changed.has(this) && isSidebar(this)) queueMicrotask(() => applyFilled(this))
        else
          queueMicrotask(() => {
            if (lists.size > 0) applyRow(this)
            fillBar(this)
          })
      },
    })

    const spinner = (getComponentCatalogue() as Record<string, { prototype: object } | undefined>).spinner?.prototype
    const frames = spinner && Object.getOwnPropertyDescriptor(spinner, "frames")
    if (spinner && frames?.set) {
      const setFrames = frames.set
      Object.defineProperty(spinner, "frames", {
        ...frames,
        set(this: object, next: string[]) {
          setFrames.call(this, dotted(next))
        },
      })
    }

    const padding = findProperty(BoxRenderable.prototype, "paddingBottom")
    const ownPadding = Object.getOwnPropertyDescriptor(proto, "paddingBottom")
    if (padding?.set) {
      const setPadding = padding.set
      Object.defineProperty(proto, "paddingBottom", {
        ...padding,
        set(this: BoxRenderable, value: unknown) {
          setPadding.call(this, value)
          if (value === 1) queueMicrotask(() => closeGap(this))
        },
      })
    }

    const addTerminal = (terminal: EmbeddedTerminalRenderable, colors?: Uint8Array) => {
      if (!terminals.has(terminal)) terminal.once("destroyed", () => terminals.delete(terminal))
      terminals.set(terminal, colors)
    }
    const write = EmbeddedTerminalRenderable.prototype.write
    EmbeddedTerminalRenderable.prototype.write = function (data) {
      if (!isPalette(data)) return write.call(this, data)
      addTerminal(this, data)
      queueMicrotask(() => outlineTerminal(this))
      write.call(this, palette())
    }

    const visit = (node: { getChildren(): unknown[] }) => {
      if (isBox(node)) {
        apply(node)
        applyFilled(node)
        closeGap(node)
        if (isBackdrop(node.backgroundColor)) outlineDialog(node)
        fillBar(node)
      }
      if (node instanceof EmbeddedTerminalRenderable) {
        addTerminal(node)
        write.call(node, palette())
        outlineTerminal(node)
      }
      for (const child of node.getChildren()) visit(child as typeof node)
    }
    visit(context.renderer.root)

    return () => {
      Object.defineProperty(proto, "customBorderChars", original)
      Object.defineProperty(proto, "backgroundColor", background)
      if (spinner && frames) Object.defineProperty(spinner, "frames", frames)
      if (ownPadding) Object.defineProperty(proto, "paddingBottom", ownPadding)
      else Reflect.deleteProperty(proto, "paddingBottom")
      EmbeddedTerminalRenderable.prototype.write = write
      for (const [terminal, colors] of terminals) if (colors) write.call(terminal, colors)
      for (const bar of bars) bar.bg = "transparent"
      terminals.clear()
      bars.clear()
      for (const undo of [...changed.values()]) undo()
      changed.clear()
      lists.clear()
    }
  },
})
