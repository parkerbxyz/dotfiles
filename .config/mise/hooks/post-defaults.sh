#!/usr/bin/env bash
#
# mise bootstrap post-defaults hook: restarts apps and says what's left to do. Never fails the run.

# mise doesn't restart apps after writing their settings
killall Dock Finder 2>/dev/null
echo "Trackpad, Dark mode and battery percentage changes take effect after you log out and back in." >&2

# Safari's settings (and reading ~/Desktop's attributes below) need Full Disk Access
if ! head -c 1 "/Library/Application Support/com.apple.TCC/TCC.db" &>/dev/null; then
  # __CFBundleIdentifier: bundle ID of the app running this
  app=$(osascript -e "name of application id \"${__CFBundleIdentifier:-}\"" 2>/dev/null) || app="your terminal app"
  open "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
  echo "Safari's settings weren't applied. Give $app Full Disk Access in the System Settings pane that just opened," >&2
  echo "then quit and reopen $app and run the setup again." >&2
# Safari creates its settings folder on first launch; until then mise writes where Safari won't look
elif [[ ! -d ~/Library/Containers/com.apple.Safari ]]; then
  open -a Safari
  echo "Safari's settings weren't applied. Safari has been opened once to create its settings folder; quit it, then run the setup again." >&2
# iCloud marks ~/Desktop with this attribute when Desktop & Documents sync is on
elif ! xattr -p com.apple.icloud.desktop ~/Desktop &>/dev/null; then
  open "x-apple.systempreferences:com.apple.systempreferences.AppleIDSettings:icloud"
  echo "In the iCloud settings that just opened, turn on Drive → Desktop & Documents Folders." >&2
fi
