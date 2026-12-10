#!/usr/bin/env bash
#
# mise bootstrap post-user hook: restarts apps, turns off Safari's AutoFill and says what's
# left to do. Never fails the run.

# mise doesn't restart apps after writing their settings, so restart the Dock and Finder
# when theirs differ from what the pre-defaults hook recorded (or there's no record).
for app in Dock Finder; do
  domain="com.apple.$(tr '[:upper:]' '[:lower:]' <<<"${app}")"
  before="$(cat "${TMPDIR:-/tmp}/${domain}.before" 2>/dev/null)"
  if [[ "$(defaults export "${domain}" - 2>/dev/null | shasum)" != "${before}" ]]; then
    killall "${app}" 2>/dev/null
  fi
done
echo "Trackpad, Dark mode and battery percentage changes take effect after you log out and back in." >&2

# Safari's settings and ~/Desktop's attributes need Full Disk Access.
full_disk_access=""
head -c 1 "/Library/Application Support/com.apple.TCC/TCC.db" &>/dev/null && full_disk_access=1

if [[ -n "${full_disk_access}" ]]; then
  # iCloud marks ~/Desktop with this attribute when Desktop & Documents sync is on.
  if ! xattr -p com.apple.icloud.desktop ~/Desktop &>/dev/null; then
    open "x-apple.systempreferences:com.apple.systempreferences.AppleIDSettings:icloud"
    echo "In the iCloud settings that just opened, turn on Drive → Desktop & Documents Folders." >&2
  fi
else
  # __CFBundleIdentifier: bundle ID of the app running this
  terminal_app=$(osascript -e "name of application id \"${__CFBundleIdentifier:-}\"" 2>/dev/null) || terminal_app="your terminal app"
  open "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
  echo "Give ${terminal_app} Full Disk Access in the System Settings pane that just opened; once the setup finishes, quit and reopen ${terminal_app}." >&2
fi

# Safari creates its settings folder on first launch.
safari_container=~/Library/Containers/com.apple.Safari
if [[ ! -d ${safari_container} ]]; then
  open -a Safari
  echo "Safari has been opened once to create its settings folder; quit it." >&2
elif [[ -n "${full_disk_access}" ]]; then
  # mise would stop at this setting without Full Disk Access, so it's set here instead.
  defaults write "${safari_container}/Data/Library/Preferences/com.apple.Safari" AutoFillPasswords -bool false || true
fi
