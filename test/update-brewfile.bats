#!/usr/bin/env bats

setup() {
  bats_require_minimum_version 1.5.0
  cd "$BATS_TEST_TMPDIR" || return 1
  mkdir script
  cp "$BATS_TEST_DIRNAME/../script/update-brewfile" script/
  echo 'brew "existing"' >Brewfile
  export PATH=/usr/bin:/bin
  export -f mas code brew
  unset DUMP_STATUS
}

mas() { :; }
code() { :; }
brew() {
  cat
  return "${DUMP_STATUS:-0}"
}

@test "A complete dump replaces the Brewfile with grouped packages and aligned descriptions" {
  echo 'mas "Old app", id: 42' >>Brewfile
  echo 'vscode "example.old"' >>Brewfile
  run -0 "$BASH" script/update-brewfile <<'DUMP'
# Standalone comment

tap "example/tools"
# JSON processor
brew "jq"
# Terminal
cask "ghostty"
mas "GarageBand", id: 1
mas "iMovie", id: 2
mas "Keynote", id: 3
mas "Numbers", id: 4
mas "Pages", id: 5
# Excluded app
mas "Redacted", id: 6
mas "Missing ID"
mas "Malformed ID", id: 42x
# Unavailable app
mas "HyperList", id: 0
mas "Pages Pro", id: 7
# Unsupported package
go "example.org/tool"
vscode "example.long-extension-name"
DUMP
  diff -u - Brewfile <<'EXPECTED'
# Taps
tap "example/tools"

# Formulae
brew "jq"      # JSON processor

# Casks
cask "ghostty" # Terminal

# Mac App Store
mas "Pages Pro", id: 7

# VS Code Extensions
vscode "example.long-extension-name"
EXPECTED
}

expect_unchanged() {
  cp Brewfile original
  run -1 "$BASH" script/update-brewfile
  diff -u original Brewfile
}

@test "A successful dump with no usable App Store apps preserves the Brewfile" {
  echo 'mas "Example", id: 42' >>Brewfile
  expect_unchanged <<'DUMP'
mas "Example", id: 0
vscode "example.extension"
DUMP
  [[ "$output" == *"Mac App Store"* ]]
}

@test "A successful dump missing VS Code extensions preserves the Brewfile" {
  echo 'vscode "example.extension"' >>Brewfile
  expect_unchanged <<<'mas "Example", id: 42'
  [[ "$output" == *"VS Code Extensions"* ]]
}

@test "A successful dump can omit sections that had no packages" {
  echo '# Mac App Store' >>Brewfile
  run -0 "$BASH" script/update-brewfile <<<'brew "updated"'
  grep -Fx 'brew "updated"' Brewfile
}

@test "A failed dump cannot overwrite the Brewfile with partial output" {
  DUMP_STATUS=1 expect_unchanged <<<'brew "partial"'
}

@test "An empty dump leaves the Brewfile unchanged" {
  expect_unchanged </dev/null
}

@test "A dump with only invalid App Store IDs leaves the Brewfile unchanged" {
  expect_unchanged <<<'mas "Example", id: 0'
}

@test "Missing mas leaves the Brewfile unchanged" {
  unset -f mas
  expect_unchanged <<<'brew "partial"'
  [[ "$output" == *"mas on PATH"* ]]
}

@test "Missing code leaves the Brewfile unchanged" {
  unset -f code
  expect_unchanged <<<'brew "partial"'
  [[ "$output" == *"code on PATH"* ]]
}
