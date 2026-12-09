#!/usr/bin/env bash
#
# mise bootstrap pre-dotfiles hook: moves files where links go aside, to the folder
# script/bootstrap names, right before mise links the dotfiles.

set -o errexit -o nounset -o pipefail

[[ -n "${DOTFILES_BACKUP_DIR:-}" ]] || exit 0

repo_config="$(cd -P "$(dirname "$0")/../.." && pwd)"

# mise replaces a ~/.config link to another folder without asking, and Brewfile apps can
# create a ~/.config folder after the preview, so check it here. Copy app settings the
# repo lacks first, through whatever ~/.config points to.
# macOS's rsync replaces what the repo has with a link despite --ignore-existing, so list
# links where the repo already has something, such as Stow's links into it, to leave out.
links_the_repo_has() {
  local link relative_path
  find "${HOME}/.config/" -type l -print0 | while IFS= read -r -d '' link; do
    relative_path="${link#"${HOME}/.config/"}"
    if [[ -e "${repo_config}/${relative_path}" || -L "${repo_config}/${relative_path}" ]]; then
      echo "/${relative_path}"
    fi
  done
}

config_in_the_way=""
if [[ -d "${HOME}/.config" && ! "${HOME}/.config" -ef "${repo_config}" ]]; then
  copy_status=0
  rsync -a --ignore-existing --exclude-from=<(links_the_repo_has) "${HOME}/.config/" "${repo_config}" ||
    copy_status=$?
  case "${copy_status}" in
    0) ;;
    # Some files couldn't be read or vanished; moving ~/.config aside keeps them.
    23 | 24) echo "Some files in ~/.config couldn't be copied (see above). They're in ${DOTFILES_BACKUP_DIR}/.config." >&2 ;;
    *) exit "${copy_status}" ;;
  esac
  config_in_the_way=".config"
fi

printf '%s\n' "${DOTFILES_IN_THE_WAY:-}" "${config_in_the_way}" |
  sort -u | while IFS= read -r relative_path; do
    [[ -n "${relative_path}" ]] || continue
    mkdir -p "${DOTFILES_BACKUP_DIR}/$(dirname "${relative_path}")"
    mv "${HOME}/${relative_path}" "${DOTFILES_BACKUP_DIR}/${relative_path}"
  done
