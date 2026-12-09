#!/usr/bin/env bash
#
# mise bootstrap pre-defaults hook: quits System Settings, which can write its own values back over the ones mise is about to write.

killall "System Settings" 2>/dev/null || true
