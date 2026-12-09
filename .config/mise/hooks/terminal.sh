#!/usr/bin/env bash
#
# mise bootstrap final hook: adds the xyz profile to Terminal. Importing makes Terminal save
# its preferences, which can undo the defaults step, so it makes xyz the default again.
# Never fails the run.

if ! defaults read com.apple.Terminal "Window Settings" 2>/dev/null | grep -q '^ *xyz = '; then
  # Opening a .terminal file adds its profile (and opens a window with it).
  open "$(cd -P "$(dirname "$0")/../../.." && pwd)/terminal/xyz.terminal"
  sleep 1
  defaults write com.apple.Terminal "Default Window Settings" -string xyz
  defaults write com.apple.Terminal "Startup Window Settings" -string xyz || true
fi
