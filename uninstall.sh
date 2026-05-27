#!/usr/bin/env bash
# uninstall.sh - reverse install.sh.
# Resumes anything paused, removes the user-level files, and removes the
# sudoers entry if it was ever installed.

set -euo pipefail

USER_BIN="$HOME/.local/bin"
SWIFTBAR_DIR="$HOME/SwiftBarPlugins"

if [ -x "$USER_BIN/hotspot-mode" ]; then
    echo "==> Resuming any paused targets"
    "$USER_BIN/hotspot-mode" off || true
fi

echo "==> Removing CLI and plugin"
rm -f "$USER_BIN/hotspot-mode"
rm -f "$SWIFTBAR_DIR/hotspot-mode.10s.sh"

if [ -f /etc/sudoers.d/hotspot-mode-system ]; then
    echo "==> Removing sudoers entry (requires admin auth)"
    osascript -e 'do shell script "rm -f /etc/sudoers.d/hotspot-mode-system" with administrator privileges with prompt "Remove hotspot-mode sudoers entry"' >/dev/null
fi

echo "Done."
