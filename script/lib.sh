# shellcheck shell=bash
#
# Helpers shared by the scripts in this folder. Source this file; don't run it.

step() { printf '\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
ok() { printf '  \033[32m✓\033[0m %s\n' "$*"; }
note() { printf '  \033[33m!\033[0m %s\n' "$*"; }

# The setup scripts use HOME for the checkout and mise uses ~ for its targets.
check_dotfiles_home() {
  if [[ "${MISE_TILDE_HOME:-}" == /* && ! "${MISE_TILDE_HOME}" -ef "${HOME}" ]]; then
    echo "Stopped: mise and setup use different home folders. Unset MISE_TILDE_HOME and rerun setup." >&2
    return 1
  fi
}
