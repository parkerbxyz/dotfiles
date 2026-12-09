#!/usr/bin/env bash
#
# mise bootstrap final hook: adds the xyz profile to Terminal, which the defaults step made
# the default. Never fails the run.

if ! defaults read com.apple.Terminal "Window Settings" 2>/dev/null | grep -q '^ *xyz = '; then
  # Opening a .terminal file adds its profile (and opens a window with it).
  open "$(cd -P "$(dirname "$0")/../../.." && pwd)/terminal/xyz.terminal" || exit 0
  sleep 1
fi
