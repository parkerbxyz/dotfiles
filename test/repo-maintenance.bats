#!/usr/bin/env bats

isolate() {
  local name settings
  cd "$1" || return 1
  settings="$(git rev-parse --local-env-vars)"
  while read -r name; do unset "$name"; done <<<"$settings"
  export HOME="$PWD" GIT_ALLOW_PROTOCOL=file GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid
  export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.invalid
}

# Each test copies the pre-fetch checkout. Only its simulated origin has advanced.
setup_file() {
  isolate "$BATS_FILE_TMPDIR"
  git init -qb main origin
  git -C origin commit -qm base --allow-empty
  git -C origin branch finished
  git -C origin branch live
  git -C origin switch -qc feature
  echo first >origin/file
  git -C origin add file
  git -C origin commit -qm feature
  git -C origin switch -q main
  git clone -q origin template
  git -C template config url."$PWD/origin".insteadOf https://github.com/example/repo.git
  git -C template remote set-url origin https://github.com/example/repo.git
  git -C template branch -q merged origin/finished
  git -C template branch -q squashed origin/feature
  git -C template switch -qc later origin/feature
  echo unpublished >>template/file
  git -C template commit -qam later
  git -C template switch -q main
  git -C origin merge --squash feature
  git -C origin commit -qm squash
  git -C origin branch -D feature finished
  git -C origin tag remote-tag
  head="$(git -C template rev-parse squashed)"
  later="$(git -C template rev-parse later)"
  merge="$(git -C origin rev-parse main)"
  export head later
  # Only the first result matches both the PR head and the merged history.
  printf '%s\t%s\t%s\n' "$head" main "$merge" "$later" release "$merge" "$later" main "$head" >pulls
}

# Simulate work arriving between the merge check and the GitHub response.
gh() {
  if [[ -n "${NEW_WORK:-}" ]]; then
    git switch -q squashed
    echo unpublished >>file
    case "$NEW_WORK" in
    commit) git commit -qam unpublished ;;
    stash) git stash push -qm unpublished ;;
    esac
    git switch -q main
  fi
  cat "$HOME/pulls"
}

setup() {
  bats_require_minimum_version 1.5.0
  isolate "$BATS_TEST_TMPDIR"
  unset NEW_WORK
  local scripts="$BATS_TEST_DIRNAME/../script"
  export PATH="$scripts:$PATH"
  export -f gh
  maintain="$scripts/repo-maintenance"
  repo="projects/work in progress"
  mkdir projects
  cp -R "$BATS_FILE_TMPDIR/template" "$repo"
  cp "$BATS_FILE_TMPDIR/pulls" .
}

branches() {
  local dir="$1"
  shift
  git -C "$dir" branch --format='%(refname:short)' | diff -u <(printf '%s\n' "$@") -
}

previewed() {
  awk '$1 == "Would" { print $NF }' <<<"$output" | sort | diff -u <(printf '%s\n' "$@") -
}

@test "Status finds local work and skips clean clones despite inherited Git settings" {
  git clone -q "$BATS_FILE_TMPDIR/origin" projects/clean
  git -C "$repo" branch local-only
  git -C "$repo" switch -q later
  touch "$repo/draft"
  git -C "$repo" stash push -qu -m 'save for later'
  touch "$repo/new file"
  git -C "$repo" show-ref >before
  export GIT_WORK_TREE="$PWD/projects/clean" GIT_INDEX_FILE="$PWD/projects/clean/.git/index"
  run -0 "$maintain" --recursive --root projects
  [[ "$output" == *'1 of 2'* && "$output" == *'save for later'* ]]
  grep -q 'later.*ahead 1.*1 changed file' <<<"$output"
  grep -q 'local-only.*no upstream' <<<"$output"
  unset GIT_WORK_TREE GIT_INDEX_FILE
  git -C "$repo" show-ref | diff -u before -
}

@test "Dirty checkouts and previews leave the current branch and refs untouched" {
  git -C "$repo" switch -q later
  touch "$repo/new file"
  git -C "$repo" show-ref >before
  export GIT_WORK_TREE="$BATS_FILE_TMPDIR/template" GIT_INDEX_FILE="$BATS_FILE_TMPDIR/template/.git/index"
  "$maintain" --root "$repo" prune
  unset GIT_WORK_TREE GIT_INDEX_FILE
  rm "$repo/new file"
  "$maintain" --root="$repo" prune -n
  git -C "$repo" show-ref | diff -u before -
  [[ "$(git -C "$repo" branch --show-current)" == later ]]
}

@test "Both previews select verified merges, not later commits" {
  git -C "$repo" fetch -qp origin
  git -C "$repo" show-ref >before
  run -0 git -C "$repo" prune-branches --dry-run
  previewed merged squashed
  run -0 env PATH=/usr/bin:/bin "$maintain" --root "$repo" prune -n
  previewed merged squashed
  git -C "$repo" show-ref | diff -u before -
}

@test "An unavailable GitHub API keeps unverified squash merges" {
  rm pulls
  git -C "$repo" fetch -qp origin
  run -0 git -C "$repo" prune-branches -n
  previewed merged
  git -C "$repo" prune-branches
  branches "$repo" later main squashed
}

@test "New commits during GitHub verification prevent deletion" {
  git -C "$repo" branch -D later
  NEW_WORK=commit git -C "$repo" prune-branches
  branches "$repo" main squashed
  [[ "$(git -C "$repo" rev-parse squashed^)" == "$head" ]]
}

@test "New stashes during GitHub verification prevent deletion" {
  git -C "$repo" branch -D later
  NEW_WORK=stash git -C "$repo" prune-branches
  branches "$repo" main squashed
  [[ "$(git -C "$repo" show stash:file)" == *unpublished* ]]
}

@test "A branch advanced at deletion time keeps its new commit and upstream" {
  cd "$repo" || return 1
  git() {
    if [[ "$1" == update-ref && " $* " == *' -d refs/heads/merged '* ]]; then
      command git update-ref refs/heads/merged "$later"
    fi
    command git "$@"
  }
  export -f git
  run ! git-prune-branches
  [[ "$(git rev-parse merged)" == "$later" ]]
  [[ "$(git config branch.merged.merge)" == refs/heads/finished ]]
}

@test "A renamed branch keeps its stash without protecting unrelated branches at the same commit" {
  cd "$repo" || return 1
  git switch -qc original origin/finished
  touch draft
  git stash push -qu -m draft
  git branch -m renamed
  git switch -q main
  git prune-branches
  branches . later main renamed
  run ! git config --get branch.merged.remote
}

@test "Cleanup protects local-only, live, checked-out and stashed branches and local tags" {
  cd "$repo" || return 1
  git branch local-only
  git branch -q live origin/live
  git worktree add -qb busy ../linked origin/finished
  git branch -q other origin/finished
  git branch -q desktop origin/finished
  git switch -qc named origin/finished
  touch draft
  git stash push -qu -m 'save for later !!GitHub_Desktop<other>'
  git switch -qc unnamed origin/finished
  touch draft
  git stash push -qu
  git stash store -m 'desktop: !!GitHub_Desktop<desktop>' 'stash@{1}'
  git switch -q main
  git config fetch.pruneTags true
  git config --add remote.origin.fetch '+refs/tags/*:refs/tags/*'
  git tag local-tag
  git prune-branches
  branches . busy desktop later live local-only main named other unnamed
  [[ "$(git tag --list)" == local-tag && "$(git rev-parse later)" == "$later" ]]
  run -0 "$maintain"
  grep -q 'later.*gone' <<<"$output"
  grep -q 'main.*behind' <<<"$output"
}

@test "Stashes made without a checked-out branch appear in status" {
  cd "$repo" || return 1
  git switch -q --detach
  touch draft
  git stash push -qu -m 'detached draft'
  run -0 "$maintain"
  [[ "$output" == *'detached draft'* ]]
}

@test "Status surfaces a clean detached commit that has no branch" {
  git clone -q "$BATS_FILE_TMPDIR/origin" detached
  git -C detached switch -q --detach
  run -0 "$maintain" --root detached
  [[ "$output" == *'no issues found'* ]]
  git -C detached commit -qm unpublished --allow-empty
  run -0 "$maintain" --root detached
  [[ "$output" == *detached*"$(git -C detached rev-parse --short HEAD)"* ]]
}

@test "Recursive status includes separate Git directories but not linked worktrees" {
  git clone -q --separate-git-dir="$PWD/metadata" "$BATS_FILE_TMPDIR/origin" projects/separate
  git -C projects/separate branch local-only
  git -C projects/separate worktree add -q --detach ../linked
  touch projects/linked/draft
  ln -s separate projects/alias
  run -0 "$maintain" status --recursive --root projects
  [[ "$output" == *'2 of 2'* && "$output" == *'local-only'* ]]
}

@test "An invalid nested checkout cannot redirect pruning to its parent" {
  git -C "$repo" show-ref >before
  mkdir -p "$repo/nested/.git"
  run ! "$maintain" --root "$repo/nested" prune --recursive
  git -C "$repo" show-ref | diff -u before -
  run ! --separate-stderr "$maintain" status --recursive --root projects
  [[ -z "$output" ]]
}

@test "A recursive sweep reports every failure and still visits healthy checkouts" {
  cp -R "$BATS_FILE_TMPDIR/template" projects/clean
  git -C projects/clean remote set-url origin "$HOME/missing"
  git -C projects/clean remote set-head origin -d
  git init -qb main projects/broken
  git -C "$repo" fetch -qp origin
  run ! "$maintain" --root projects
  for mode in --dry-run ""; do
    run ! --separate-stderr "$maintain" --root projects prune --recursive ${mode:+"$mode"}
    grep -wq clean <<<"$stderr"
    grep -wq broken <<<"$stderr"
    if [[ -n "$mode" ]]; then previewed merged squashed; fi
  done
  branches projects/clean later main merged squashed
  branches "$repo" later main
}

@test "Status distinguishes numeric branch names" {
  git -C "$repo" branch 001
  git -C "$repo" switch -qc 1
  touch "$repo/new"
  run -0 "$maintain" --root "$repo"
  grep -q '^  1 .*changed file' <<<"$output"
  grep -q '^  001 .*no upstream' <<<"$output"
}

@test "Restricted fetches cannot prune local branches or mistake live upstreams for deleted ones" {
  cd "$repo" || return 1
  git branch private/work
  git config --add remote.origin.fetch '+refs/heads/private/*:refs/heads/private/*'
  git branch -q restricted origin/live
  git config --add remote.origin.fetch '^refs/heads/live'
  git update-ref -d refs/remotes/origin/live
  git prune-branches
  branches . later main private/work restricted
}

@test "Cleanup follows a renamed default and stops on stale, absent or misdirected defaults" {
  git clone -q "$BATS_FILE_TMPDIR/origin" origin
  git clone -q origin narrow
  git -C origin branch old
  git -C origin branch temporary main^
  git -C narrow fetch -q origin
  git -C narrow branch -q old-only origin/old
  git -C narrow branch -q next origin/temporary
  git -C origin switch -qc next main^
  git -C origin branch -D old temporary
  git -C narrow prune-branches
  branches narrow main next old-only
  git -C narrow config --replace-all remote.origin.fetch '+refs/heads/main:refs/remotes/origin/next'
  git -C narrow config --add remote.origin.fetch '+refs/heads/old*:refs/remotes/origin/old*'
  run ! git -C narrow prune-branches
  git -C narrow remote set-branches origin next
  git -C origin switch -q main
  run ! git -C narrow prune-branches
  git -C origin switch -qc unfetched
  run ! git -C narrow prune-branches
  branches narrow main next old-only
}
