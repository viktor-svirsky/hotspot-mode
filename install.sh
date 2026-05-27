#!/usr/bin/env bash
# install.sh - install hotspot-mode.
#
# Default: installs CLI and SwiftBar plugin (no sudo).
# --with-system: also installs /etc/sudoers.d/hotspot-mode-system so the
# tool can pause Time Machine + Spotlight without a password prompt.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USER_BIN="$HOME/.local/bin"
SWIFTBAR_DIR="$HOME/SwiftBarPlugins"
USER_NAME="$(id -un)"

WITH_SYSTEM=0
case "${1:-}" in
    --with-system) WITH_SYSTEM=1 ;;
    "")            ;;
    *) echo "usage: $(basename "$0") [--with-system]" >&2; exit 1 ;;
esac

echo "==> Installing CLI to $USER_BIN/hotspot-mode"
mkdir -p "$USER_BIN"
install -m 0755 "$REPO_ROOT/bin/hotspot-mode" "$USER_BIN/hotspot-mode"

if [ -d "$SWIFTBAR_DIR" ]; then
    echo "==> Installing SwiftBar plugin"
    install -m 0755 "$REPO_ROOT/swiftbar/hotspot-mode.10s.sh" "$SWIFTBAR_DIR/hotspot-mode.10s.sh"
else
    echo "==> Skipping SwiftBar plugin ($SWIFTBAR_DIR not found)"
fi

if [ "$WITH_SYSTEM" = "1" ]; then
    STAGE="$(mktemp -d -t hotspot-mode-install)"
    trap 'rm -rf "$STAGE"' EXIT
    sed "s/__USER__/$USER_NAME/g" "$REPO_ROOT/sudoers/hotspot-mode-system" > "$STAGE/sudoers"
    cat > "$STAGE/install-root.sh" <<EOF
#!/bin/bash
set -e
install -m 0440 -o root -g wheel "$STAGE/sudoers" /etc/sudoers.d/hotspot-mode-system
/usr/sbin/visudo -c -f /etc/sudoers.d/hotspot-mode-system
EOF
    chmod +x "$STAGE/install-root.sh"
    echo "==> Requesting admin auth for sudoers entry"
    osascript -e "do shell script \"$STAGE/install-root.sh 2>&1\" with administrator privileges with prompt \"Install hotspot-mode sudoers (TM + Spotlight pause)\"" >/dev/null
    echo "==> Verifying passwordless sudo for system features"
    if sudo -ln 2>&1 | grep -q "/usr/bin/tmutil disable"; then
        echo "    OK"
    else
        echo "    WARN: sudoers entry didn't take effect"
    fi
fi

echo
echo "Install complete."
echo "Usage:"
echo "  hotspot-mode status   # query state"
echo "  hotspot-mode on       # pause upload daemons (and optionally TM + Spotlight)"
echo "  hotspot-mode off      # resume them"
echo
if [ "$WITH_SYSTEM" = "1" ]; then
    echo "System features: Time Machine + Spotlight will auto-engage on toggle."
else
    echo "System features OFF. Re-run with --with-system to enable TM + Spotlight pause."
fi
echo
echo "If SwiftBar is running, hit 'Refresh All Plugins' to load the menu item."
