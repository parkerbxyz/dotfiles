# shellcheck shell=bash
#
# Helpers shared by the scripts in this folder. Source this file; don't run it.

step() { printf '\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
ok() { printf '  \033[32m✓\033[0m %s\n' "$*"; }
note() { printf '  \033[33m!\033[0m %s\n' "$*"; }

# A dated folder for files moved out of the way of dotfile links.
dotfiles_backup_dir() { printf '%s\n' "${HOME}/.pre-dotfiles-$(date +%Y%m%d-%H%M%S)"; }

# Lists, relative to ~, the files mise won't replace with dotfile links.
dotfiles_in_the_way() {
  mise dot apply --dry-run 2>&1 | sed -n '/refusing to overwrite/,$s/^  ~\///p' || true
}

preview_bootstrap() {
  local preview errors status=0
  preview="$(NO_COLOR=1 mise bootstrap --dry-run "$@" 2>&1)" || status=$?
  printf '%s\n' "${preview}"
  [[ ${status} -eq 0 ]] && return 0

  # mise groups deferred errors under one prefix. Keep continuation lines, not the footer.
  errors="$(sed -n '
    /^mise ERROR /,$ {
      /^mise ERROR Version: /d
      /^mise ERROR Run with --verbose /d
      p
    }
  ' <<<"${preview}")"
  [[ ${status} -eq 1 && "${errors}" != *$'\n'* &&
    "${errors}" == "mise ERROR cannot write com.apple.Safari: Safari is sandboxed and has no container yet;"* ]] || return 1
  note "You can apply the other changes now. Open Safari once and rerun setup for its settings."
}
