#!/usr/bin/env bash
#
# Install Brewfile items, reusing the check from script/bootstrap when available.

set -euo pipefail

# Use the dotfiles Brewfile even when bootstrap runs from another project.
export HOMEBREW_BUNDLE_FILE="${HOME}/.dotfiles/Brewfile"

brewfile_status=""
if [[ -n "${BREWFILE_STATUS_FILE:-}" ]]; then
  read -r brewfile_status <"${BREWFILE_STATUS_FILE}" || true
fi

case "${brewfile_status}" in
  satisfied) exit 0 ;;
  missing) ;;
  *) brew bundle check --no-upgrade >/dev/null 2>&1 && exit 0 ;;
esac

if ! brew bundle install --no-upgrade; then
  echo "Some Brewfile items failed. For App Store apps, sign in and retry." >&2
  # A failed hook stops mise. Let script/bootstrap report it at the end.
  if [[ -n "${BREWFILE_STATUS_FILE:-}" ]]; then
    echo "failed" >"${BREWFILE_STATUS_FILE}"
  fi
fi
