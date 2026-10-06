import { expect, test } from 'claude-code/testing'

import { parseStatus } from './parse'

test('parses branch, ahead/behind and files', () => {
  const snap = parseStatus('## main...origin/main [ahead 2, behind 1]\n M src/a.ts\nA  b.ts\n?? c.txt\n', 1)
  expect(snap.branch).toBe('main')
  expect(snap.ahead).toBe(2)
  expect(snap.behind).toBe(1)
  expect(snap.files.map(f => f.path)).toEqual(['src/a.ts', 'b.ts', 'c.txt'])
  expect(snap.files[1]?.index).toBe('A')
})

test('handles a fresh repo and a clean tree', () => {
  const snap = parseStatus('## No commits yet on main\n', 1)
  expect(snap.branch).toBe('main')
  expect(snap.files).toEqual([])
})
