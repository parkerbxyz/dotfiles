#!/usr/bin/env bash
#
# mise bootstrap post-user hook: restarts apps and says what's left to do.

# mise doesn't restart apps after writing their settings.
killall Dock Finder 2>/dev/null
echo "Trackpad, Dark mode and battery percentage changes take effect after you log out and back in." >&2

# Safari's settings and ~/Desktop's attributes need Full Disk Access.
if head -c 1 "/Library/Application Support/com.apple.TCC/TCC.db" &>/dev/null; then
  # iCloud marks ~/Desktop with this attribute when Desktop & Documents sync is on.
  if ! xattr -p com.apple.icloud.desktop ~/Desktop &>/dev/null; then
    open "x-apple.systempreferences:com.apple.systempreferences.AppleIDSettings:icloud"
    echo "In the iCloud settings that just opened, turn on Drive → Desktop & Documents Folders." >&2
  fi
else
  # __CFBundleIdentifier: bundle ID of the app running this
  terminal_app=$(osascript -e "name of application id \"${__CFBundleIdentifier:-}\"" 2>/dev/null) || terminal_app="your terminal app"
  open "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
  echo "Give ${terminal_app} Full Disk Access in the System Settings pane that just opened. Once setup finishes, quit and reopen ${terminal_app}, then run setup again." >&2
fi
