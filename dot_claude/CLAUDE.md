# Global Instructions

## Subagent

Before spawing a subagent or writing a workflow script, load the `subagent-orchestration` skill. It holds the model, effort, review and test-gate rules.

## Git

In a repository, when tests and lint pass (or the project has no checks), automatically stage and commit the changes using the /conventional-commits skill. Do not push or create PRs unless asked.

Follow the /write-pull-requests skill when creating PRs.

