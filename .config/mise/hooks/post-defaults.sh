#!/usr/bin/env bash
#
# mise bootstrap post-defaults hook: restarts apps, turns off Safari's AutoFill and says what's left to do.

# mise doesn't restart apps after writing their settings
killall Dock Finder 2>/dev/null
echo "Trackpad, Dark mode and battery percentage changes take effect after you log out and back in." >&2

# Safari's settings need Full Disk Access, and mise stops its whole run at a setting it can't write, so AutoFill is set here
safari_ready=true
# Safari creates its settings folder on first launch
if [[ ! -d ~/Library/Containers/com.apple.Safari ]]; then
  open -a Safari
  echo "Safari has been opened once to create its settings folder; quit it." >&2
  safari_ready=false
fi
if ! head -c 1 "/Library/Application Support/com.apple.TCC/TCC.db" &>/dev/null; then
  # __CFBundleIdentifier: bundle ID of the app running this
  app=$(osascript -e "name of application id \"${__CFBundleIdentifier:-}\"" 2>/dev/null) || app="your terminal app"
  open "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
  echo "Give $app Full Disk Access in the System Settings pane that just opened; once the setup finishes, quit and reopen $app." >&2
  safari_ready=false
fi
if [[ $safari_ready == false ]]; then
  echo "Then run the setup again to turn off Safari's AutoFill." >&2
  exit 1
fi
defaults write ~/Library/Containers/com.apple.Safari/Data/Library/Preferences/com.apple.Safari AutoFillPasswords -bool false || exit

# iCloud marks ~/Desktop with this attribute when Desktop & Documents sync is on
if ! xattr -p com.apple.icloud.desktop ~/Desktop &>/dev/null; then
  open "x-apple.systempreferences:com.apple.systempreferences.AppleIDSettings:icloud"
  echo "In the iCloud settings that just opened, turn on Drive → Desktop & Documents Folders." >&2
fi
