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
  echo "$4" >>"$HOME/requests"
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
  mkdir -p .local/bin
  ln -s "$BATS_TEST_DIRNAME/../script/repo-maintenance" .local/bin/repo-maintenance
  export PATH="$HOME/.local/bin:$PATH"
  export -f gh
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

record_git_config() {
  export config_keys='^(credential\.|remote\.origin\.url$)'
  git() {
    local dir=. subcommand="$1"
    if [[ "$1" == -C ]]; then dir="$2" subcommand="$3"; fi
    if [[ "$subcommand" == fetch || "$subcommand" == status ]]; then
      command git -C "$dir" config --get-regexp "$config_keys" >"$HOME/$subcommand.config" || [[ $? == 1 ]] || return 1
    elif [[ "$subcommand" == config && "${*: -1}" == remote.origin.url ]]; then
      echo origin >>"$HOME/lookups"
    fi
    command git "$@"
  }
  export -f git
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
  run -0 repo-maintenance --recursive --root projects
  [[ "$output" == *'1 of 2'* && "$output" == *'save for later'* ]]
  grep -q 'later.*ahead 1.*1 changed file' <<<"$output"
  grep -q 'local-only.*no upstream' <<<"$output"
  unset GIT_WORK_TREE GIT_INDEX_FILE
  git -C "$repo" show-ref | diff -u before -
}

@test "Pruning with local changes keeps the default and checked-out branches" {
  cd "$repo" || return 1
  git switch -q squashed
  # Both main and merged lose their upstream, but only merged should be pruned.
  git branch -q --set-upstream-to=origin/finished main
  git fetch -qp origin
  echo staged >file
  git add file
  echo modified >file
  echo untracked >"new file"

  git show-ref >"$HOME/before"
  run -0 repo-maintenance --root="$PWD" prune -n
  previewed merged
  git show-ref | diff -u "$HOME/before" -

  GIT_WORK_TREE="$HOME/missing" GIT_INDEX_FILE="$HOME/pulls" repo-maintenance prune
  branches . later main squashed
  [[ "$(git branch --show-current)" == squashed ]]
  [[ "$(git rev-parse HEAD)" == "$head" ]]
  [[ "$(git show :file)" == staged ]]
  [[ "$(cat file)" == modified ]]
  [[ "$(cat 'new file')" == untracked ]]
}

@test "A bare dash cannot redirect cleanup to the previous checkout" {
  git init -qb main ./-
  touch ./-/draft
  export OLDPWD="$PWD/$repo"
  record_git_config
  git -C "$repo" show-ref >before
  run -2 repo-maintenance prune --root -
  [[ "$output" == *'./-'* ]]
  [[ ! -e fetch.config ]]
  run -2 repo-maintenance status --root=-
  [[ "$output" == *'./-'* ]]
  git -C "$repo" show-ref | diff -u before -
  run -0 repo-maintenance status --root ./-
  [[ "$output" == *'1 changed file'* ]]
}

@test "Recursive pruning keeps credential helpers without inheriting the caller's repo settings" {
  git init -qb main
  git config credential.helper caller-only
  git -C "$repo" config credential.https://github.com.helper target
  local helpers=(-c credential.https://github.com.helper= -c credential.https://github.com.helper='test helper')
  export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=credential.interactive GIT_CONFIG_VALUE_0=false
  record_git_config
  git -C "$repo" "${helpers[@]}" config --get-regexp "$config_keys" >expected
  git -c alias.maintain='!repo-maintenance' "${helpers[@]}" \
    -c remote.origin.url="$HOME/missing" maintain prune --recursive --root projects
  diff -u expected fetch.config
  branches "$repo" later main
}

@test "Pruning ignores a broken caller checkout when given a healthy root" {
  git init -qb main
  echo '[broken' >.git/config
  GIT_DIR=.git repo-maintenance prune --root "$repo"
  branches "$repo" later main
}

@test "Status and prune previews ignore the caller's credential settings" {
  record_git_config
  git -C "$repo" config --get-regexp "$config_keys" >expected
  export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=credential.helper GIT_CONFIG_VALUE_0=caller
  repo-maintenance status --root "$repo"
  diff -u expected status.config
  rm status.config
  repo-maintenance prune -n --root "$repo"
  diff -u expected status.config
}

@test "Invalid command configuration stops pruning before fetch" {
  record_git_config
  git -C "$repo" show-ref >before
  run ! env GIT_CONFIG_COUNT=bad repo-maintenance prune --recursive --root projects
  [[ ! -e fetch.config ]]
  run ! git -c credential.helper -c alias.maintain='!repo-maintenance' maintain prune --recursive --root projects
  [[ "$output" == *'missing a value'* ]]
  [[ ! -e fetch.config ]]
  git -C "$repo" show-ref | diff -u before -
}

@test "Unmerged commits use the fetched default, including detached HEAD and missing origin HEAD" {
  cd "$repo" || return 1
  git config include.path "$BATS_TEST_DIRNAME/../.gitconfig"
  git fetch -q origin
  git branch topic origin/main
  git remote set-head origin -d
  git switch -q --detach topic
  git commit -qm unpublished --allow-empty
  run -0 git unmerged-commits topic
  [[ -z "$output" ]]
  run -0 git unmerged-commits
  [[ "$output" == "$(git log -1 --oneline)" ]]
}

@test "Prune previews select verified merges, not later commits" {
  git -C "$repo" fetch -qp origin
  git -C "$repo" show-ref >before
  record_git_config
  run -0 repo-maintenance prune --dry-run --root "$repo"
  previewed merged squashed
  [[ "$(cat lookups)" == origin ]]
  printf 'repos/example/repo/commits/%s/pulls\n' "$later" "$head" | diff -u - requests
  cd "$repo" || return 1
  run -0 env PATH="$HOME/.local/bin:/usr/bin:/bin" repo-maintenance prune -n
  previewed merged squashed
  git show-ref | diff -u "$HOME/before" -
}

@test "An unavailable GitHub API keeps unverified squash merges" {
  rm pulls
  git -C "$repo" fetch -qp origin
  run -0 repo-maintenance prune -n --root "$repo"
  previewed merged
  repo-maintenance prune --root "$repo"
  branches "$repo" later main squashed
}

@test "New commits during GitHub verification prevent deletion" {
  git -C "$repo" branch -D later
  NEW_WORK=commit repo-maintenance prune --root "$repo"
  branches "$repo" main squashed
  [[ "$(git -C "$repo" rev-parse squashed^)" == "$head" ]]
}

@test "New stashes during GitHub verification prevent deletion" {
  git -C "$repo" branch -D later
  NEW_WORK=stash repo-maintenance prune --root "$repo"
  branches "$repo" main squashed
  [[ "$(git -C "$repo" show stash:file)" == *unpublished* ]]
}

@test "Cleanup preserves a branch checked out in another worktree after verification" {
  cd "$repo" || return 1
  git worktree add -q --detach ../linked
  tip="$(git rev-parse merged)"
  git() {
    command git "$@" || return
    if [[ "$1" == for-each-ref && "${*: -1}" == refs/heads/merged ]]; then
      command git -C ../linked switch -q merged
    fi
  }
  export -f git
  run ! repo-maintenance prune
  [[ "$(git -C ../linked branch --show-current)" == merged ]]
  [[ "$(git -C ../linked rev-parse HEAD)" == "$tip" ]]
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
  repo-maintenance prune
  branches . busy desktop later live local-only main named other unnamed
  [[ "$(git tag --list)" == local-tag && "$(git rev-parse later)" == "$later" ]]
  run -0 repo-maintenance
  grep -q 'later.*gone' <<<"$output"
  grep -q 'main.*behind' <<<"$output"
}

@test "Stashes made without a checked-out branch appear in status" {
  cd "$repo" || return 1
  git switch -q --detach
  touch draft
  git stash push -qu -m 'detached draft'
  run -0 repo-maintenance
  [[ "$output" == *'detached draft'* ]]
}

@test "Status surfaces a clean detached commit that has no branch" {
  git clone -q "$BATS_FILE_TMPDIR/origin" detached
  git -C detached switch -q --detach
  run -0 repo-maintenance --root detached
  [[ "$output" == *'no issues found'* ]]
  git -C detached commit -qm unpublished --allow-empty
  run -0 repo-maintenance --root detached
  [[ "$output" == *detached*"$(git -C detached rev-parse --short HEAD)"* ]]
}

@test "An invalid nested checkout cannot redirect pruning to its parent" {
  git -C "$repo" show-ref >before
  mkdir -p "$repo/nested/.git"
  run ! repo-maintenance --root "$repo/nested" prune --recursive
  git -C "$repo" show-ref | diff -u before -
  run ! --separate-stderr repo-maintenance status --recursive --root projects
  [[ -z "$output" ]]
}

@test "A recursive sweep reports every failure and still visits healthy checkouts" {
  cp -R "$BATS_FILE_TMPDIR/template" projects/clean
  git -C projects/clean remote set-url origin "$HOME/missing"
  git -C projects/clean remote set-head origin -d
  git init -qb main projects/broken
  git -C "$repo" fetch -qp origin
  run ! repo-maintenance --root projects
  for mode in --dry-run ""; do
    run ! --separate-stderr repo-maintenance prune --recursive --root projects ${mode:+"$mode"}
    grep -wq clean <<<"$stderr"
    grep -wq broken <<<"$stderr"
    if [[ -n "$mode" ]]; then
      previewed merged squashed
      branches "$repo" later main merged squashed
    fi
  done
  branches projects/clean later main merged squashed
  branches "$repo" later main
}

@test "Status distinguishes numeric branch names" {
  git -C "$repo" branch 001
  git -C "$repo" switch -qc 1
  touch "$repo/new"
  run -0 repo-maintenance --root "$repo"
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
  repo-maintenance prune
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
  repo-maintenance prune --root narrow
  branches narrow main next old-only
  git -C narrow config --replace-all remote.origin.fetch '+refs/heads/main:refs/remotes/origin/next'
  git -C narrow config --add remote.origin.fetch '+refs/heads/old*:refs/remotes/origin/old*'
  run ! repo-maintenance prune --root narrow
  git -C narrow remote set-branches origin next
  git -C origin switch -q main
  run ! repo-maintenance prune --root narrow
  git -C origin switch -qc unfetched
  run ! repo-maintenance prune --root narrow
  branches narrow main next old-only
}
