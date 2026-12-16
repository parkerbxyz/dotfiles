#!/usr/bin/env bats

setup() {
  bats_require_minimum_version 1.5.0
  # shellcheck source-path=SCRIPTDIR source=../script/lib.sh
  source "$BATS_TEST_DIRNAME/../script/lib.sh"
  safari="cannot write com.apple.Safari: Safari is sandboxed and has no container yet; open Safari once, then run this again"
}

mise() {
  echo "$*"
  [[ -n "${failure:-}" ]] || return 0
  echo "mise WARN  defaults: $safari" >&2
  echo "mise ERROR $failure" >&2
  echo "mise ERROR Version: 2026.12.10" >&2
  echo "mise ERROR Run with --verbose or MISE_VERBOSE=1 for more information" >&2
  return 1
}

@test "A successful preview keeps the selected steps and shows the plan" {
  run -0 preview_bootstrap --skip-dirty --skip packages
  [[ "$output" == "bootstrap --dry-run --skip-dirty --skip packages" ]]
}

@test "Only the missing Safari container can be deferred until apply" {
  failure="$safari (not written: AutoFillPasswords)"
  run -0 preview_bootstrap
  [[ "$output" == *"$failure"* ]]
  [[ "$output" == *"Open Safari once"* ]]
}

@test "A Safari warning cannot mask an unrelated preview failure" {
  failure="failed to preview dotfiles"
  run -1 preview_bootstrap
  [[ "$output" == *"$failure"* ]]
}

@test "A second error in the same mise report stops the preview" {
  failure="$safari (not written: AutoFillPasswords)"$'\n'"cannot write com.example.App: permission denied"
  run -1 preview_bootstrap
  [[ "$output" == *"$failure"* ]]
}
