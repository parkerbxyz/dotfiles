#!/usr/bin/env bash
#
# mise bootstrap pre-defaults hook: stops the run until Safari's settings can be written,
# then quits System Settings.

# Safari's settings need Full Disk Access
if ! head -c 1 "/Library/Application Support/com.apple.TCC/TCC.db" >/dev/null 2>&1; then
  # __CFBundleIdentifier: bundle ID of the app running this
  app=$(osascript -e "name of application id \"${__CFBundleIdentifier:-}\"" 2>/dev/null) || app="your terminal app"
  open "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
  echo "Give $app Full Disk Access in the System Settings pane that just opened," >&2
  echo "then quit and reopen $app and run the setup again." >&2
  exit 1
fi

# Safari creates its settings folder on first launch; until then mise writes where Safari won't look
if [[ ! -d ~/Library/Containers/com.apple.Safari ]]; then
  open -a Safari
  echo "Safari has been opened once to create its settings folder. Quit it, then run the setup again." >&2
  exit 1
fi

# An open System Settings can write its own values back over the ones mise is about to write
killall "System Settings" 2>/dev/null || true
