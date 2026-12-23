import type { EngineInterface } from 'claude-code'

/**
 * The name the person gave this session with /rename, or undefined.
 *
 * The mod API has no name to ask for, so it is read from the status file each
 * running session keeps in Claude Code's config folder. That file is
 * undocumented: anything unexpected in it reads as no name.
 */
export async function readSessionName($: EngineInterface): Promise<string | undefined> {
  try {
    const { transcriptPath } = await $.session.info()
    const end = transcriptPath.lastIndexOf('/projects/')
    if (end < 0) return undefined
    const folder = `${transcriptPath.slice(0, end)}/sessions`
    const id = await $.session.id()
    for (const entry of await $.fs.list(folder)) {
      // Only the status files: the folder also holds keys, which are never opened.
      if (entry.kind !== 'file' || !/^\d+\.json$/.test(entry.name)) continue
      const status = await readStatus($, `${folder}/${entry.name}`)
      if (status?.sessionId === id) {
        return status.nameSource === 'user' && typeof status.name === 'string' ? status.name : undefined
      }
    }
  } catch {
    // No folder, or no leave to read it.
  }
  return undefined
}

type Status = { sessionId?: unknown; name?: unknown; nameSource?: unknown }

/** One status file; undefined where it went away or was half written. */
async function readStatus($: EngineInterface, path: string): Promise<Status | undefined> {
  try {
    return JSON.parse(await $.fs.read(path)) as Status
  } catch {
    return undefined
  }
}
