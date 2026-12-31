#!/usr/bin/env bash
# Read-only feature inventory.
# Usage: trail.sh [status | next | show <ID> | <ID>]
#
# States: planned   no verified revision recorded
#         accepted  every acceptance box ticked, no verified revision
#         partial   verified revision is good, acceptance boxes still open
#         verified  verified revision is good and every box is ticked
#         stale     code changed after the verified revision
#         unconfirmed  revision missing or rewritten (squash, rebase)
# Once the verified commit is on the default branch, only later
# "<ID> - " commits ("Feat: " prefix optional) can make that feature stale.
set -euo pipefail
shopt -s nullglob

usage() { echo "Usage: trail.sh [status | next | show <ID> | <ID>]" >&2; exit 2; }

mode=status
want=
case "$#:${1-}" in
  0:|1:status) ;;
  1:next) mode=next ;;
  1:show|1:-*) usage ;;
  1:*) mode=show; want=$1 ;;
  2:show) mode=show; want=$2 ;;
  *) usage ;;
esac
id_re='^[A-Za-z0-9][A-Za-z0-9._-]*$'
if [ "$mode" = show ] && ! [[ $want =~ $id_re ]]; then usage; fi

root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "Not in a git worktree" >&2; exit 1; }
cd "$root"

# Everything except the trail itself. Source code under features/ still counts.
code=(. ':(exclude,glob)features/*/plan.md' ':(exclude,glob)features/*/evidence/**')

# The default branch, both as last fetched and as checked out locally.
default_refs=
origin_head=$(git symbolic-ref -q refs/remotes/origin/HEAD || true)
if [ -n "$origin_head" ]; then default_refs=$origin_head; fi
for name in "${origin_head#refs/remotes/origin/}" main master; do
  if [ -n "$name" ] && git show-ref --verify --quiet "refs/heads/$name"; then
    default_refs="$default_refs refs/heads/$name"
    break
  fi
done

in_default() {
  local d
  for d in $default_refs; do
    if git merge-base --is-ancestor "$1" "$d" 2>/dev/null; then return 0; fi
  done
  return 1
}

# Git before 2.36 has no "worktree list -z".
list_worktrees() {
  git worktree list --porcelain -z 2>/dev/null || git worktree list --porcelain | tr '\n' '\0'
}
trees=("$root")
while IFS= read -r -d '' field; do
  case "$field" in
    'worktree '*)
      tree=${field#worktree }
      if [ "$tree" != "$root" ] && [ -d "$tree" ]; then trees+=("$tree"); fi
      ;;
  esac
done < <(list_worktrees)

refs=$(git for-each-ref --format='%(refname)' refs/heads refs/remotes | grep -v '/HEAD$' || true)

short_branch() {
  local b
  case "$1" in
    refs/heads/*) b=${1#refs/heads/} ;;
    refs/remotes/*) b=${1#refs/remotes/}; b=${b#*/} ;;
    *) b=$1 ;;
  esac
  printf '%s' "$b"
}

# ---- next --------------------------------------------------------------
next_number=1
reserve_id() {
  local number re='^[Ff]([0-9]+)(\.[0-9]+)?$'
  if [[ $1 =~ $re ]]; then
    number=$((10#${BASH_REMATCH[1]}))
    if [ "$number" -ge "$next_number" ]; then next_number=$((number + 1)); fi
  fi
}

if [ "$mode" = next ]; then
  branch_re='(^|/)([Ff][0-9]+(\.[0-9]+)?)([-_/]|$)'
  for tree in "${trees[@]}"; do
    for dir in "$tree"/features/*/; do dir=${dir%/}; reserve_id "${dir##*/}"; done
  done
  while IFS= read -r ref; do
    [ -n "$ref" ] || continue
    branch=$(short_branch "$ref")
    if [[ $branch =~ $branch_re ]]; then reserve_id "${BASH_REMATCH[2]}"; fi
    while IFS= read -r path; do reserve_id "${path#features/}"; done \
      < <(git ls-tree -d --name-only "$ref" features/)
  done <<< "$refs"
  while IFS= read -r id; do reserve_id "$id"; done \
    < <(git log --all --format=%s 2>/dev/null | sed -nE 's/^(Feat: )?([Ff][0-9]+(\.[0-9]+)?) - .*/\2/p')
  printf 'F%03d\n' "$next_number"
  exit 0
fi

# ---- status and show ---------------------------------------------------
seen='
'
rows=
matched=0

own_branch() {
  local re="(^|/)${2//./\\.}([-_]|\$)"
  [[ $1 =~ $re ]]
}

# inspect_plan ID REF TREE BRANCH   (TREE is empty for a committed ref)
inspect_plan() {
  local id=$1 ref=$2 tree=$3 branch=$4
  local content subject commit='' code_commit='' date=- accepted total verified state=planned merged=unknown ok=0 dirty_matters=0
  [[ $id =~ $id_re ]] || return 0
  if [ "$mode" = show ] && [ "$id" != "$want" ]; then return 0; fi
  case "$seen" in *$'\n'"$id"$'\n'*) return 0 ;; esac
  seen="$seen$id
"
  if [ -n "$tree" ]; then
    content=$(tr -d '\r' < "$tree/features/$id/plan.md")
  else
    content=$(git show "$ref:features/$id/plan.md" | tr -d '\r')
  fi
  subject="^(Feat: )?${id//./\\.} - "

  if [ "$mode" = show ]; then
    matched=1
    printf 'Feature: %s\nSource: %s\n\n%s\n\nCommits:\n' "$id" "${tree:-$ref}" "$content"
    git log --all --format='%h %s' -E --grep="$subject" 2>/dev/null || true
    return 0
  fi

  if [ -n "$ref" ]; then
    commit=$(git log -1 --format=%H -E --grep="$subject" "$ref")
    code_commit=$(git log -1 --format=%H -E --grep="$subject" "$ref" -- "${code[@]}")
    [ -n "$commit" ] || commit=$(git log -1 --format=%H "$ref" -- "features/$id/plan.md")
  fi
  if [ -n "$commit" ]; then date=$(git show -s --format=%cs "$commit"); fi

  # Boxes count only under "## Acceptance".
  read -r accepted total < <(printf '%s\n' "$content" | awk '
    /^## / { on = ($0 ~ /^## Acceptance[ \t]*$/) }
    on && /^[ \t]*- \[[ xX]\] / { t++; if ($0 ~ /^[ \t]*- \[[xX]\]/) a++ }
    END { print a+0, t+0 }')
  verified=$(printf '%s\n' "$content" |
    sed -nE 's/^[[:space:]]*([-*][[:space:]]+)?[*`]*Verified-Commit[*`]*:[*`]*[[:space:]]*`?([0-9a-fA-F]{7,40}).*$/\2/p' | tail -1)

  if [ "$total" -gt 0 ] && [ "$accepted" -eq "$total" ]; then state=accepted; fi

  if [ -n "$verified" ]; then
    if [ -z "$ref" ] || ! git rev-parse -q --verify "$verified^{commit}" >/dev/null; then
      state=unconfirmed
    elif git merge-base --is-ancestor "$verified" "$ref"; then
      ok=1
      if in_default "$verified"; then
        # Delivered: unrelated later work must not invalidate it.
        if [ -n "$(git log -1 --format=%H -E --grep="$subject" "$verified..$ref" -- "${code[@]}")" ]; then ok=0; fi
      else
        dirty_matters=1
        if ! git diff --quiet "$verified" "$ref" -- "${code[@]}"; then ok=0; fi
      fi
      if [ -n "$tree" ]; then
        if own_branch "$branch" "$id" || [ -n "$(git -C "$tree" status --porcelain -- "features/$id/plan.md")" ]; then
          dirty_matters=1
        fi
        if [ "$dirty_matters" -eq 1 ] && [ -n "$(git -C "$tree" status --porcelain --untracked-files=all -- "${code[@]}")" ]; then ok=0; fi
      fi
      [ "$ok" -eq 1 ] || state=stale
    else
      # Squashed or rebased: trust it only if the delivered code is identical.
      if [ -n "$code_commit" ] && git diff --quiet "$verified" "$code_commit" -- "${code[@]}"; then
        ok=1
      else
        state=unconfirmed
      fi
    fi
    if [ "$ok" -eq 1 ]; then
      if [ "$state" = accepted ]; then state=verified; else state=partial; fi
    fi
  fi

  if [ -n "$default_refs" ]; then
    merged=-
    if [ -n "$code_commit" ]; then
      if in_default "$code_commit"; then merged=yes; else merged=no; fi
    fi
  fi
  rows="$rows$(printf '%-12s %-8s %-12s %-12s %s' "$id" "$accepted/$total" "$date" "$state" "$merged")
"
}

# visit_tree TREE PRIORITY / visit_ref REF PRIORITY
# With PRIORITY=1 only a feature's own branch with unmerged or uncommitted
# work is read, so a stale copy elsewhere cannot hide it.
visit_tree() {
  local tree=$1 priority=$2 ref branch plan id
  ref=$(git -C "$tree" rev-parse -q --verify HEAD || true)
  branch=$(git -C "$tree" branch --show-current 2>/dev/null || true)
  for plan in "$tree"/features/*/plan.md; do
    id=${plan%/plan.md}; id=${id##*/}
    if [ "$priority" -eq 1 ]; then
      own_branch "$branch" "$id" || continue
      if [ -n "$ref" ] && in_default "$ref" &&
         [ -z "$(git -C "$tree" status --porcelain -- "features/$id")" ]; then continue; fi
    fi
    inspect_plan "$id" "$ref" "$tree" "$branch"
  done
}

visit_ref() {
  local ref=$1 priority=$2 branch path id
  branch=$(short_branch "$ref")
  if [ "$priority" -eq 1 ] && in_default "$ref"; then return 0; fi
  while IFS= read -r path; do
    case "$path" in
      features/*/plan.md)
        id=${path#features/}; id=${id%/plan.md}
        [[ $id != */* ]] || continue
        if [ "$priority" -eq 1 ]; then own_branch "$branch" "$id" || continue; fi
        inspect_plan "$id" "$ref" "" "$branch"
        ;;
    esac
  done < <(git ls-tree -r --name-only "$ref" -- features)
}

for priority in 1 0; do
  for tree in "${trees[@]}"; do visit_tree "$tree" "$priority"; done
  while IFS= read -r ref; do
    [ -z "$ref" ] || visit_ref "$ref" "$priority"
  done <<< "$refs"
done

if [ "$mode" = status ]; then
  printf '%-12s %-8s %-12s %-12s %s\n' Feature Accept Last-Commit State Merged
  printf '%s' "$rows" | LC_ALL=C sort
elif [ "$matched" -eq 0 ]; then
  echo "Feature $want not found" >&2
  exit 1
fi
