#!/usr/bin/env bash
#
# mise bootstrap pre-dotfiles hook: right before mise links the dotfiles, copies app
# settings in ~/.config that the repo lacks into it, then moves files where links go aside,
# to the folder script/bootstrap names. Stops the run if the copy fails. Takes the repo's
# .config folder.

set -euo pipefail

[[ -n "${DOTFILES_BACKUP_DIR:-}" ]] || exit 0

repo_config="$1"

# mise replaces a ~/.config link to another folder without asking, and installed apps can
# create a ~/.config folder after the preview, so check it here. Copy app settings the
# repo lacks first, through whatever ~/.config points to. cp -n never replaces anything the
# repo has. It exits 1 when it skips something but says nothing, and it notes sockets as
# "(not copied)", so any other message means a copy failed: stop then, before anything
# moves.
config_in_the_way=""
if [[ -d "${HOME}/.config" && ! "${HOME}/.config" -ef "${repo_config}" ]]; then
  copy_errors="$(cp -Rn "${HOME}/.config/." "${repo_config}/" 2>&1 | grep -v ' (not copied)\.$')" || true
  if [[ -n "${copy_errors}" ]]; then
    echo "${copy_errors}" >&2
    echo "Stopped before moving anything: some of ~/.config couldn't be copied into the repo (see above). A file named there may be left partly copied in the repo's .config: delete it, fix the cause, and run script/bootstrap again." >&2
    exit 1
  fi
  config_in_the_way=".config"
fi

printf '%s\n' "${DOTFILES_IN_THE_WAY:-}" "${config_in_the_way}" |
  sort -u | while IFS= read -r relative_path; do
    [[ -n "${relative_path}" ]] || continue
    mkdir -p "${DOTFILES_BACKUP_DIR}/$(dirname "${relative_path}")"
    mv "${HOME}/${relative_path}" "${DOTFILES_BACKUP_DIR}/${relative_path}"
  done
