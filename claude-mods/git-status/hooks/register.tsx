import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register } from 'claude-code'

import { parseStatus } from './parse'

const PANE = 'git-status'
const POLL_MS = 3000
const snapshot = atom({ plugin: 'git-status', key: 'snapshot' } as const, null)

const refresh = async ($: EngineInterface) => {
  const updatedAt = Date.now()
  try {
    const { exitCode, stdout, stderr } = await $.process.run(
      ['git', 'status', '--porcelain=v1', '--branch'],
      { timeoutMs: 10000 },
    )
    const next =
      exitCode === 0
        ? parseStatus(stdout, updatedAt)
        : { isRepo: false, branch: '', ahead: 0, behind: 0, files: [], error: stderr.trim(), updatedAt }
    await update($, snapshot, () => next)
  } catch (err) {
    const error = err instanceof Error ? err.message : String(err)
    await update($, snapshot, () => ({ isRepo: false, branch: '', ahead: 0, behind: 0, files: [], error, updatedAt }))
  }
}

// Color for a porcelain status letter.
const colorOf = (code: string) =>
  code === '?' ? 'gray' : code === 'D' ? 'red' : code === 'A' ? 'green' : code === 'U' ? 'magenta' : 'yellow'

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: 'git-status',
      description: 'Show the git status of this directory in a pane',
    })
    void refresh($)
    $.clock.every(POLL_MS, () => void refresh($))
    void $.ui.open({ id: PANE, title: 'Git status' })

    return next(e)
  })

  on('command.run', { command: 'git-status' }, async $ => {
    await refresh($)
    await $.ui.open({ id: PANE, title: 'Git status' })

    return { text: 'Git status pane opened.' }
  })

  // Refresh as soon as a tool that may have changed the tree finishes.
  on('tool.call', async ($, e, next) => {
    const ran = await next(e)
    if (['Bash', 'Edit', 'Write', 'NotebookEdit'].includes(e.tool)) void refresh($)

    return ran
  })

  on('ui.render', { component: 'Pane', requestId: PANE }, async ($, e) => {
    const { Box, Text, Button } = $.ui.resolve(e)
    const snap = await read($, snapshot)
    const room = Math.max(1, (e.viewport?.rows ?? 24) - 6)
    const refreshButton = (
      <Button key="refresh" hotkey="r" plain dimColor onPress={() => refresh($)}>
        refresh
      </Button>
    )

    if (!snap) return <Text dimColor>Reading git status…</Text>
    if (!snap.isRepo)
      return (
        <Box flexDirection="column">
          <Text dimColor>Not a git repository.</Text>
          {snap.error && <Text dimColor wrap="truncate-end">{snap.error}</Text>}
          {refreshButton}
        </Box>
      )

    const shown = snap.files.slice(0, room)
    const hidden = snap.files.length - shown.length

    return (
      <Box flexDirection="column">
        <Box flexDirection="row" gap={1}>
          <Text bold color="cyan">{snap.branch}</Text>
          {snap.ahead > 0 && <Text color="green">↑{snap.ahead}</Text>}
          {snap.behind > 0 && <Text color="red">↓{snap.behind}</Text>}
        </Box>
        {shown.length === 0 && <Text dimColor>Working tree clean.</Text>}
        {shown.map(file => (
          <Box key={file.path} flexDirection="row" gap={1}>
            <Text>
              <Text color={colorOf(file.index)}>{file.index}</Text>
              <Text color={colorOf(file.tree)}>{file.tree}</Text>
            </Text>
            <Text wrap="truncate-start">{file.path}</Text>
          </Box>
        ))}
        {hidden > 0 && <Text dimColor>…and {hidden} more</Text>}
        {refreshButton}
      </Box>
    )
  })
}
