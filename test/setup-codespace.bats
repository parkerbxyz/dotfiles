#!/usr/bin/env bats

setup() {
  bats_require_minimum_version 1.5.0
  cd "$BATS_TEST_TMPDIR" || return 1
  export HOME="$PWD" PATH=/usr/bin:/bin
  mkdir -p .dotfiles/{script,.config/mise}
  cp "$BATS_TEST_DIRNAME"/../script/{lib.sh,setup-codespace} .dotfiles/script/
  echo existing >.gitconfig
  export -f mise curl sudo
}

curl() { return 1; }
sudo() { return 1; }

mise() {
  case "$1" in
    config)
      [[ "$MISE_ENV" == codespaces && "$MISE_CONFIG_DIR" -ef "$HOME/.dotfiles/.config/mise" ]] || return 2
      [[ -z "${CONFIG_ERROR:-}" ]] && return 0
      echo "$CONFIG_ERROR" >&2
      return 1
      ;;
    dot)
      printf 'refusing to overwrite\n  ~/.gitconfig\n' >&2
      return 1
      ;;
    bootstrap) echo applied >.gitconfig ;;
  esac
}

@test "Codespaces backs up conflicting files before applying dotfiles" {
  run -0 "$BASH" .dotfiles/script/setup-codespace
  grep -qx applied .gitconfig
  grep -qx existing .pre-dotfiles-*/.gitconfig
}

@test "An outdated mise leaves existing dotfiles in place" {
  CONFIG_ERROR="mise is too old" run -1 "$BASH" .dotfiles/script/setup-codespace
  [[ "$output" == *"mise is too old"* ]]
  grep -qx existing .gitconfig
}
