#!/usr/bin/env bats

setup() {
  bats_require_minimum_version 1.5.0
  cd "$BATS_TEST_TMPDIR" || return 1
  export HOME="$PWD" PATH="$PWD/image:/usr/bin:/bin"
  mkdir -p image local/bin .dotfiles/{script,.config/mise}
  local scripts="$BATS_TEST_DIRNAME/../script"
  cp "$scripts/lib.sh" .dotfiles/script/
  sed "s|/usr/local/bin|$HOME/local/bin|g" "$scripts/setup-codespace" >.dotfiles/script/setup-codespace
  echo 'min_version = "2026.12.9"' >.dotfiles/.config/mise/config.toml
  echo 'min_version = "2026.12.10"' >.dotfiles/.config/mise/config.codespaces.toml
  export -f curl sudo
  cat >mise-stub <<'SH'
#!/bin/bash
case "$1" in
  --version) echo "${VERSION:?cannot read mise version} linux-x64" ;;
  bootstrap) echo "$0 $*" ;;
esac
SH
  chmod +x mise-stub
  cp mise-stub image/mise
}

curl() { :; }
sudo() {
  [[ "$1" == "MISE_INSTALL_PATH=$HOME/local/bin/mise" && "$2" == "MISE_VERSION=2026.12.10" ]] || return 1
  cp mise-stub local/bin/mise
}

@test "A fresh codespace installs the required release even when the shared minimum is newer" {
  rm image/mise
  echo 'min_version = "2026.12.10"' >.dotfiles/.config/mise/config.toml
  echo 'min_version = "2026.12.9"' >.dotfiles/.config/mise/config.codespaces.toml
  run -0 "$BASH" .dotfiles/script/setup-codespace
  [[ "$output" == *"local/bin/mise bootstrap --yes --save-env"* ]]
}

@test "Codespaces upgrades an older mise and bootstraps with it ahead of the image's copy" {
  VERSION=2026.12.9 run -0 "$BASH" .dotfiles/script/setup-codespace
  [[ "$output" == *"local/bin/mise bootstrap --yes --save-env"* ]]
}

@test "Codespaces keeps a mise that meets both minimum versions" {
  VERSION=2026.12.10 run -0 "$BASH" .dotfiles/script/setup-codespace
  [[ "$output" == *"image/mise bootstrap --yes --save-env"* ]]
  [[ ! -e local/bin/mise ]]
}

@test "A failed mise version check reports the error instead of reinstalling" {
  VERSION="" run -1 "$BASH" .dotfiles/script/setup-codespace
  [[ "$output" == *"cannot read mise version"* ]]
  [[ ! -e local/bin/mise ]]
}
