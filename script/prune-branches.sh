#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C GIT_OPTIONAL_LOCKS=0

# Only unused local branches with a missing origin upstream are candidates.
candidates() {
  local fields='%(refname:lstrip=2) %(objectname) %(upstream:remoteref) %(upstream:remotename) %(upstream:track)'
  git for-each-ref --format="%(if)%(worktreepath)%(then)%(else)$fields%(end)" "$@" |
    awk '$3 ~ /^refs\/heads\// && $4 == "origin" && $5 == "[gone]" { print $1, $2, $3 }'
}

has_stash() {
  local subject
  while IFS= read -r subject; do
    case "$subject" in
    "On $1:"* | "WIP on $1:"* | *"!!GitHub_Desktop<$1>") return 0 ;;
    esac
  done <<<"$stashes"
  return 1
}

merged_pr() {
  local tip="$1" pulls head target merge
  [[ -n "$repo" ]] || return 1
  if ! pulls="$(gh api --hostname github.com "repos/$repo/commits/$tip/pulls" --paginate \
    --jq '.[] | select(.merged_at) | [.head.sha, .base.ref, .merge_commit_sha] | @tsv')"; then
    echo "Could not verify $tip on GitHub; keeping the branch." >&2
    return 1
  fi
  while read -r head target merge; do
    [[ "$head" == "$tip" && "$target" == "$base" && "$merge" =~ ^[0-9a-f]{40}$ ]] || continue
    git merge-base --is-ancestor "$merge" "$ref" && return 0
  done <<<"$pulls"
  return 1
}

prune_mode="${1:-}"
if [[ $# != 1 || ("$prune_mode" != --apply && "$prune_mode" != --dry-run) ]]; then
  echo "Use repo-maintenance prune [-n | --dry-run]." >&2
  exit 2
fi

changes="$(git status --porcelain --untracked-files=normal)"
if [[ -n "$changes" ]]; then
  echo "Skipping checkout with uncommitted changes." >&2
  exit 0
fi

if [[ "$prune_mode" == --dry-run ]]; then
  ref="$(git symbolic-ref refs/remotes/origin/HEAD)"
else
  # Never let fetch --prune write to local branches or tags. Keep exclusions.
  if ! rules="$(git config --get-all remote.origin.fetch '^\^|^[^:]+:refs/remotes/origin/')"; then
    echo "No tracking rules for origin; skipping cleanup." >&2
    exit 1
  fi
  fetched="$(git fetch --stdin --refmap= --no-tags --no-prune-tags --prune --verbose --porcelain origin <<<"$rules" |
    awk '$1 != "-" { print $(NF-1), $NF }')"
  remote="$(git ls-remote --symref origin HEAD 'refs/heads/*')"
  default="$(awk '$1 == "ref:" && $3 == "HEAD" {print $2}' <<<"$remote")"
  if [[ "$default" != refs/heads/?* ]]; then
    echo "No default branch found." >&2
    exit 1
  fi
  ref="refs/remotes/origin/${default#refs/heads/}"
  tip="$(awk '$2 == "HEAD" { print $1 }' <<<"$remote")"
  if ! grep -Fxq -- "$tip $ref" <<<"$fetched"; then
    echo "Default branch ${ref#refs/remotes/} was not fetched; skipping cleanup." >&2
    exit 1
  fi
  git symbolic-ref refs/remotes/origin/HEAD "$ref"
fi

base="${ref#refs/remotes/origin/}"
pending="$(candidates refs/heads)"
[[ -n "$pending" ]] || exit 0
repo=''
github='^(https://github\.com/|ssh://git@github\.com/|git@github\.com:)([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)$'
if origin="$(git config --get remote.origin.url)" && [[ "$origin" =~ $github ]]; then
  repo="${BASH_REMATCH[2]%.git}"
fi
stashes="$(git stash list --format=%gs)"
while read -r branch tip upstream; do
  [[ "$branch" != "$base" ]] || continue
  # ls-remote prints "<hash><tab><ref>". Match the full ref, not a prefix.
  if [[ "$prune_mode" == --apply && "$remote"$'\n' == *$'\t'"$upstream"$'\n'* ]]; then continue; fi
  has_stash "$branch" && continue
  if ! git merge-base --is-ancestor "$tip" "$ref" && ! merged_pr "$tip"; then
    echo "Keeping $branch: merge not confirmed."
    continue
  fi

  # A GitHub lookup can take time. Check for new work before deleting.
  stashes="$(git stash list --format=%gs)"
  has_stash "$branch" && continue
  current="$(candidates "refs/heads/$branch")"
  [[ "$current" == "$branch $tip $upstream" ]] || continue
  if [[ "$prune_mode" == --dry-run ]]; then
    echo "Would delete (gone): $branch"
  else
    # -d misses squash merges; -D still refuses branches in use by a worktree.
    git branch -D -- "$branch"
  fi
done <<<"$pending"
