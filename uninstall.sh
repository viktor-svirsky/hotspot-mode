#!/usr/bin/env bash
# uninstall.sh - reverse install.sh and resume any paused daemons.

set -euo pipefail

USER_BIN="$HOME/.local/bin"
SWIFTBAR_DIR="$HOME/SwiftBarPlugins"

if [ -x "$USER_BIN/hotspot-mode" ]; then
    echo "==> Resuming any paused daemons"
    "$USER_BIN/hotspot-mode" off || true
fi

echo "==> Removing CLI and plugin"
rm -f "$USER_BIN/hotspot-mode"
rm -f "$SWIFTBAR_DIR/hotspot-mode.10s.sh"

echo "Done."
