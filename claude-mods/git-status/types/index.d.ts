export type GitFile = { index: string; tree: string; path: string }

export type GitSnapshot = {
  isRepo: boolean
  branch: string
  ahead: number
  behind: number
  files: GitFile[]
  error?: string
  updatedAt: number
}

declare module 'claude-code' {
  interface PluginState {
    'git-status': { snapshot: GitSnapshot | null }
  }
}
