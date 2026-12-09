#!/usr/bin/env bash
#
# mise bootstrap post-defaults hook: restarts apps and prints reminders. Never fails the run.

# mise doesn't restart apps after writing their settings
killall Dock Finder 2>/dev/null
echo "Trackpad, Dark mode and battery percentage changes take effect after you log out and back in." >&2

# iCloud marks ~/Desktop with this attribute when Desktop & Documents sync is on
if ! xattr -p com.apple.icloud.desktop ~/Desktop >/dev/null 2>&1; then
  open "x-apple.systempreferences:com.apple.systempreferences.AppleIDSettings:icloud"
  echo "In the iCloud settings that just opened, turn on Drive → Desktop & Documents Folders." >&2
fi
