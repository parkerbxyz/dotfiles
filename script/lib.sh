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

# Moves the files listed on stdin, relative to ~, into the given folder.
move_dotfiles_aside() {
  local backup_dir="$1" relative_path
  while IFS= read -r relative_path; do
    [[ -n "${relative_path}" ]] || continue
    mkdir -p "${backup_dir}/$(dirname "${relative_path}")"
    mv "${HOME}/${relative_path}" "${backup_dir}/${relative_path}"
    note "Moved ~/${relative_path} to ${backup_dir}"
  done
}
