#!/bin/bash
# Run by tmuxinator layouts' on_project_first_start, from the project root.

# In a secondary git worktree with no .env, copy the main worktree's (the first
# entry of `git worktree list`), so mise's `_.file = ".env"` and the app see it
# before setup runs.
if [[ ! -f .env ]]; then
  main=$(git worktree list --porcelain 2>/dev/null | sed -n '1s/^worktree //p')
  if [[ -n $main && $main != "$(pwd -P)" && -f $main/.env ]]; then
    cp "$main/.env" .env
  fi
fi

# Install the repo's mise tools, then run its `setup` task only if it has one:
# `mise run setup` alone exits 1 wherever the task isn't defined.
[[ -f mise.toml ]] || exit 0
mise install --yes || exit
if mise tasks info setup >/dev/null 2>&1; then
  mise run setup
fi
