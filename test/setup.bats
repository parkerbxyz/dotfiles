#!/usr/bin/env bats

setup() {
  bats_require_minimum_version 1.5.0
  cd "$BATS_TEST_TMPDIR" || return 1
  gnu_ln="$(command -v gln || command -v ln)"
  mise_bin="$(type -P mise || true)"
  export HOME="$PWD" PATH=/usr/bin:/bin
  unset MISE_TILDE_HOME BREWFILE_STATUS_FILE CONFIG_ERROR
  hooks="$BATS_TEST_DIRNAME/../.config/mise/hooks"
  mkdir -p .dotfiles/{script,.config/mise}
  cp "$BATS_TEST_DIRNAME"/../script/{lib.sh,setup-codespace} .dotfiles/script/
  export -f mise curl sudo
}

curl() { return 1; }
sudo() { return 1; }

mise() {
  [[ "$MISE_ENV" == codespaces && "$MISE_CONFIG_DIR" -ef "$HOME/.dotfiles/.config/mise" ]] || return 2
  case "$*" in
    "config ls")
      [[ -n "${CONFIG_ERROR:-}" ]] || return 0
      echo "$CONFIG_ERROR" >&2
      return 1
      ;;
    "bootstrap --yes --save-env") touch "$HOME/applied" ;;
    *) return 2 ;;
  esac
}

@test "Codespaces leaves a conflicting file in place even with --yes" {
  [[ -n "$mise_bin" ]] || skip "Requires mise"
  mkdir .config
  echo existing >.config/starship.toml
  echo replacement >.dotfiles/.config/starship.toml
  printf '[dotfiles."~/.config/starship.toml"]\nsource = "~/.dotfiles/.config/starship.toml"\n' >.dotfiles/.config/mise/config.toml

  run -1 env -i HOME="$HOME" PATH="${mise_bin%/*}:$PATH" MISE_OFFLINE=1 bash .dotfiles/script/setup-codespace
  [[ "$output" == *".config/starship.toml"* && ! -L .config/starship.toml ]]
  grep -qx existing .config/starship.toml
}

@test "Mac setup checks or creates the config link before GitHub CLI writes settings" {
  [[ -n "$mise_bin" ]] || skip "Requires mise"
  # Stand in for Homebrew's fixed path without running its installer or shell setup.
  sed 's|^brew_path=.*|brew_path=/usr/bin/true|' "$BATS_TEST_DIRNAME/../script/bootstrap" >.dotfiles/script/bootstrap
  cat >.dotfiles/.config/mise/config.toml <<'TOML'
[dotfiles."~/.config"]
source = "~/.dotfiles/.config"
mode = "symlink"

[bootstrap.hooks.pre-repos]
run = 'mkdir -p "$HOME/.config/gh" && touch "$HOME/.config/gh/config.yml"'

[bootstrap.hooks.pre-dotfiles]
run = '"{{ mise_config_dir }}/hooks/pre-dotfiles.sh" "{{ mise_config_dir }}/.."'
TOML

  mkdir .dotfiles/.config/mise/hooks
  cp "$hooks/pre-dotfiles.sh" .dotfiles/.config/mise/hooks/
  mac_setup() {
    env -i HOME="$HOME" PATH="${mise_bin%/*}:$PATH" MISE_OFFLINE=1 MISE_ENV=personal "$@" bash -c '
      uname() { echo Darwin; }
      caffeinate() { :; }
      gh() { :; }
      curl() { return 1; }
      sudo() { [[ "$1" == -v ]]; }
      source .dotfiles/script/bootstrap --yes
    '
  }

  mkdir .config
  run -1 mac_setup
  [[ "$output" == *"~/.config"* && -d .config && ! -L .config && ! -e .config/gh ]]
  mv .config settings
  ln -s settings .config
  run -1 mac_setup
  [[ "$output" == *"~/.config"* && .config -ef settings && ! -e settings/gh ]]
  rm .config
  ln -s "$HOME" home-alias
  mac_setup MISE_TILDE_HOME="$HOME/home-alias"
  [[ .config -ef .dotfiles/.config && -f .dotfiles/.config/gh/config.yml ]]
}

@test "The Mac hook refuses to redirect ~/.config but accepts a link to the repo" {
  mkdir settings
  local target
  for target in settings "$HOME/settings" missing; do
    ln -s "$target" .config
    run -1 "$hooks/pre-dotfiles.sh" .dotfiles/.config
    [[ "$output" == *"~/.config"* && "$(readlink .config)" == "$target" ]]
    rm .config
  done
  ln -s .dotfiles/.config .config
  "$hooks/pre-dotfiles.sh" .dotfiles/.config
  [[ .config -ef .dotfiles/.config ]]
}

@test "Setup refuses a different mise home but allows an alias of the same folder" {
  mkdir alternate
  MISE_TILDE_HOME="$HOME/alternate" run -1 bash .dotfiles/script/setup-codespace
  [[ "$output" == *MISE_TILDE_HOME* && ! -e applied ]]
  ln -s "$HOME" home-alias
  MISE_TILDE_HOME="$HOME/home-alias" bash .dotfiles/script/setup-codespace
  [[ -f applied ]]
}

@test "Codespaces keeps a file occupying the checkout path" {
  "$gnu_ln" --version >/dev/null 2>&1 || skip "Codespaces uses GNU ln"
  ln -s "$gnu_ln" "$HOME/ln"
  export PATH="$HOME:$PATH"
  mv .dotfiles checkout
  echo keep >.dotfiles
  run ! bash checkout/script/setup-codespace
  [[ -f .dotfiles && "$(cat .dotfiles)" == keep && ! -e applied ]]
  rm .dotfiles
  bash checkout/script/setup-codespace
  [[ .dotfiles -ef checkout && -f applied ]]
}

@test "An outdated mise stops Codespaces before bootstrap" {
  CONFIG_ERROR="mise is too old" run -1 bash .dotfiles/script/setup-codespace
  [[ "$output" == *"mise is too old"* && ! -e applied ]]
}

@test "Brewfile failure is immediate only without the wrapper's status file" {
  brew() { return 1; }
  export -f brew
  run -1 bash "$hooks/pre-packages.sh"
  export BREWFILE_STATUS_FILE="$HOME/status"
  echo missing >status
  bash "$hooks/pre-packages.sh"
  [[ "$(cat status)" == failed ]]
}
