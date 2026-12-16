#!/usr/bin/env bash
set -euo pipefail

# mise refuses real directories but repoints existing symlinks without asking.
if [[ -L "${HOME}/.config" && ! "${HOME}/.config" -ef "$1" ]]; then
  echo "Stopped: ~/.config points elsewhere. Review the link and move it aside before rerunning setup." >&2
  exit 1
fi
