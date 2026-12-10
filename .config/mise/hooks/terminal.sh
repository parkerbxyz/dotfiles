#!/usr/bin/env bash
#
# mise bootstrap final hook: adds the xyz profile to Terminal. Importing makes Terminal save
# its preferences, which can undo the defaults step, so once that save is done it makes xyz
# the default again. Takes the profile's .terminal file. Never fails the run.

terminal_has_profile() {
  defaults read com.apple.Terminal "Window Settings" 2>/dev/null | grep -q '^ *xyz = '
}

if ! terminal_has_profile; then
  # Opening a .terminal file adds its profile (and opens a window with it). The profile
  # shows up once Terminal has saved; wait up to 10 seconds for that.
  if open "$1"; then
    for _ in {1..40}; do
      terminal_has_profile && break
      sleep 0.25
    done
  fi
  if terminal_has_profile; then
    defaults write com.apple.Terminal "Default Window Settings" -string xyz
    if ! defaults write com.apple.Terminal "Startup Window Settings" -string xyz; then
      echo "Couldn't make xyz the profile Terminal opens at startup. Choose it in Terminal > Settings > General." >&2
    fi
  else
    echo "Couldn't add the xyz profile to Terminal. Open $1 yourself, then run the setup again." >&2
  fi
fi
