import type { GitSnapshot } from '../types'

// Parses `git status --porcelain=v1 --branch` output.
export const parseStatus = (stdout: string, updatedAt: number): GitSnapshot => {
  const [head = '', ...rest] = stdout.split('\n')
  const header = head.replace(/^## /, '')
  const branch = header
    .replace(/^No commits yet on /, '')
    .replace(/\.\.\..*$/, '')
    .replace(/ \[.*\]$/, '')
  const ahead = Number(/ahead (\d+)/.exec(header)?.[1] ?? 0)
  const behind = Number(/behind (\d+)/.exec(header)?.[1] ?? 0)
  const files = rest
    .filter(line => line.length > 3)
    .map(line => ({ index: line[0] ?? ' ', tree: line[1] ?? ' ', path: line.slice(3) }))

  return { isRepo: true, branch, ahead, behind, files, updatedAt }
}
