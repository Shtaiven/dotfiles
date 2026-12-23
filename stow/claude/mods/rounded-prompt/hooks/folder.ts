import type { EngineInterface } from 'claude-code'

import { lastParts, tildePath } from './layout'

/** `cwd` shortened as starship does: from the root of the git repository it is in, or with the home folder as `~`. */
export async function readFolder($: EngineInterface, cwd: string): Promise<string> {
  const home = await $.env.get('HOME')
  try {
    const { exitCode, stdout } = await $.process.run(
      ['git', 'rev-parse', '--show-toplevel', '--show-prefix'],
      { cwd, timeoutMs: 2000 },
    )
    const [root = '', prefix = ''] = stdout.split('\n')
    if (exitCode === 0 && root !== '' && root !== home) {
      const name = root.slice(root.lastIndexOf('/') + 1)
      return lastParts(`${name}/${prefix}`.replace(/\/+$/, ''))
    }
  } catch {
    // No git, or no leave to run it.
  }
  return lastParts(tildePath(cwd, home))
}
