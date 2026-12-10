#!/usr/bin/env bash
#
# mise bootstrap final hook: adds the xyz profile to Terminal. Importing makes Terminal save
# its preferences, which can undo the defaults step, so it makes xyz the default again.
# Takes the profile's .terminal file. Never fails the run.

if ! defaults read com.apple.Terminal "Window Settings" 2>/dev/null | grep -q '^ *xyz = '; then
  # Opening a .terminal file adds its profile (and opens a window with it).
  if open "$1"; then
    sleep 1
    if ! { defaults write com.apple.Terminal "Default Window Settings" -string xyz &&
      defaults write com.apple.Terminal "Startup Window Settings" -string xyz; }; then
      echo "Couldn't make xyz Terminal's default profile. In Terminal > Settings, choose it under General and click Default under Profiles." >&2
    fi
  else
    echo "Couldn't add the xyz profile to Terminal. Open $1 yourself, then run the setup again." >&2
  fi
fi
