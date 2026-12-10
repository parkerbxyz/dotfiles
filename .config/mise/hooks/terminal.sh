#!/usr/bin/env bash
#
# mise bootstrap final hook: adds the xyz profile to Terminal. Importing makes Terminal save
# its preferences, which can undo the defaults step, so it makes xyz the default again.
# Takes the profile's .terminal file. Never fails the run.

if ! defaults read com.apple.Terminal "Window Settings" 2>/dev/null | grep -q '^ *xyz = '; then
  # Opening a .terminal file adds its profile (and opens a window with it).
  if open "$1"; then
    sleep 1
    defaults write com.apple.Terminal "Default Window Settings" -string xyz
    if ! defaults write com.apple.Terminal "Startup Window Settings" -string xyz; then
      echo "Couldn't make xyz the profile Terminal opens at startup. Choose it in Terminal > Settings > General." >&2
    fi
  else
    echo "Couldn't add the xyz profile to Terminal. Open $1 yourself, then run the setup again." >&2
  fi
fi
