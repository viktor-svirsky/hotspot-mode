#!/usr/bin/env bash
# install.sh - install hotspot-mode locally. No sudo required.
#
# Lays down:
#   ~/.local/bin/hotspot-mode            (CLI, 0755)
#   ~/SwiftBarPlugins/hotspot-mode.10s.sh (SwiftBar plugin, if dir exists)
#
# Re-run safe.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USER_BIN="$HOME/.local/bin"
SWIFTBAR_DIR="$HOME/SwiftBarPlugins"

echo "==> Installing CLI to $USER_BIN/hotspot-mode"
mkdir -p "$USER_BIN"
install -m 0755 "$REPO_ROOT/bin/hotspot-mode" "$USER_BIN/hotspot-mode"

if [ -d "$SWIFTBAR_DIR" ]; then
    echo "==> Installing SwiftBar plugin"
    install -m 0755 "$REPO_ROOT/swiftbar/hotspot-mode.10s.sh" "$SWIFTBAR_DIR/hotspot-mode.10s.sh"
else
    echo "==> Skipping SwiftBar plugin ($SWIFTBAR_DIR not found)"
fi

echo
echo "Install complete."
echo "Usage:"
echo "  hotspot-mode status   # query state"
echo "  hotspot-mode on       # pause upload daemons"
echo "  hotspot-mode off      # resume them"
echo
echo "If SwiftBar is running, hit 'Refresh All Plugins' to load the menu item."
