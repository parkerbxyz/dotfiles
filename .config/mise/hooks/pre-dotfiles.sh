#!/usr/bin/env bash
#
# mise bootstrap pre-dotfiles hook: moves files where links go aside, to the folder
# script/bootstrap names, right before mise links the dotfiles.

set -euo pipefail

[[ -n "${DOTFILES_BACKUP_DIR:-}" ]] || exit 0

repo_config="$(cd -P "$(dirname "$0")/../.." && pwd)"

# mise replaces a ~/.config link to another folder without asking, and Brewfile apps can
# create a ~/.config folder after the preview, so check it here. Copy app settings the
# repo lacks first, through whatever ~/.config points to. cp -n never replaces anything the
# repo has, and exits 1 when it skips something.
config_in_the_way=""
if [[ -d "${HOME}/.config" && ! "${HOME}/.config" -ef "${repo_config}" ]]; then
  if ! cp -Rn "${HOME}/.config/." "${repo_config}/"; then
    echo "Kept the repo's version of what it already has from ~/.config. All of ~/.config is in ${DOTFILES_BACKUP_DIR}/.config." >&2
  fi
  config_in_the_way=".config"
fi

printf '%s\n' "${DOTFILES_IN_THE_WAY:-}" "${config_in_the_way}" |
  sort -u | while IFS= read -r relative_path; do
    [[ -n "${relative_path}" ]] || continue
    mkdir -p "${DOTFILES_BACKUP_DIR}/$(dirname "${relative_path}")"
    mv "${HOME}/${relative_path}" "${DOTFILES_BACKUP_DIR}/${relative_path}"
  done
