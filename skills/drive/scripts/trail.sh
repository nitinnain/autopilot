#!/usr/bin/env bash
# Read only feature trail derived from features/*/plan.md on all local branches and worktrees, and git history.
#  trail.sh         list features: accepted outcomues, last commit date, state, merged
#  trail.sh <ID>    print that feature's plan.md and commits
#  trail.sh next    print the next unused F<NNN>, also checking fetched remote branches
set -u
root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "Not in a git repo"; exit 1; }
cd "$root" || exit 1

worktrees=$(git worktree list --porcelain | sed -n 's/^worktree //p')

# Path of the worktree that has branch $1 checked out, or empty if none.
worktree_of() {
}

branch_of() {
}
has_branch() {
}

if [ $# -ge 1 ]; then
  id="$1"; found=0
  for plan in "$root"/features/*/plan.md; do
    feature=$(basename "$(dirname "$plan")")
    if [ "$feature" = "$id" ]; then
      found=1
      echo "Feature: $feature"
      echo "Plan:"
      cat "$plan"
      echo
      echo "Commits:"
      git log --oneline --decorate --color=always --no-merges --reverse --grep="^$feature:" || true
      break
    fi
  done
  [ $found -eq 0 ] && echo "Feature $id not found"
  [ "$found" -eq 1 ] && exit 0
fi

# True if code outside features/ differs from the tested commit $1 on branch $2.
is_stale() {
  branch="$1"
  commit="$2"
  # Check if the commit is reachable from the branch
  if ! git merge-base --is-ancestor "$commit" "$branch"; then
    return 0 # Stale
  fi
  # Check for changes outside features/
  if git diff --quiet "$commit" "$branch" -- . ':(exclude)features/'; then
    return 1 # Not stale
  else
    return 0 # Stale
  fi
}

# True if this record, as it stands, is already on the default branch.
is_merged() {
  branch="$1"
  commit="$2"
  default_branch=$(git symbolic-ref refs/remotes/origin/HEAD | sed 's@^refs/remotes/origin/@@')
  if git merge-base --is-ancestor "$commit" "$default_branch"; then
    return 0 # Merged
  else
    return 1 # Not merged
  fi
}

printf "%-10s %-8s %-11s %-11s %s\n" "Feature Accept Last-Commit State Merged"
n=0
ids=
for plan in "$tmp"/*.md'; do
  [ -f
