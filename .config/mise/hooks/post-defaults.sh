#!/usr/bin/env bash
#
# mise bootstrap post-defaults hook: restarts apps and says what's left to do. Fails the run when Safari's AutoFill setting couldn't be applied.

# mise doesn't restart apps after writing their settings
killall Dock Finder 2>/dev/null
echo "Trackpad, Dark mode and battery percentage changes take effect after you log out and back in." >&2

# Safari's AutoFill setting (and reading ~/Desktop's attributes below) needs Full Disk Access
if ! head -c 1 "/Library/Application Support/com.apple.TCC/TCC.db" &>/dev/null; then
  # __CFBundleIdentifier: bundle ID of the app running this
  app=$(osascript -e "name of application id \"${__CFBundleIdentifier:-}\"" 2>/dev/null) || app="your terminal app"
  open "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
  echo "Safari's AutoFill setting needs Full Disk Access. Give $app access in the System Settings pane that just opened;" >&2
  echo "once the setup finishes, quit and reopen $app and run it again." >&2
  exit 1
# Safari creates its settings folder on first launch; until then mise writes where Safari won't look
elif [[ ! -d ~/Library/Containers/com.apple.Safari ]]; then
  open -a Safari
  echo "Safari has been opened once to create its settings folder. Quit it, then run the setup again for its AutoFill setting." >&2
  exit 1
# iCloud marks ~/Desktop with this attribute when Desktop & Documents sync is on
elif ! xattr -p com.apple.icloud.desktop ~/Desktop &>/dev/null; then
  open "x-apple.systempreferences:com.apple.systempreferences.AppleIDSettings:icloud"
  echo "In the iCloud settings that just opened, turn on Drive → Desktop & Documents Folders." >&2
fi
