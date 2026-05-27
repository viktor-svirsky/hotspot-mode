#!/usr/bin/env bash
# <bitbar.title>Hotspot Mode</bitbar.title>
# <bitbar.version>v1.0</bitbar.version>
# <bitbar.author>viktor</bitbar.author>
# <bitbar.desc>Pause upload-heavy macOS daemons while tethered to a slow hotspot.</bitbar.desc>
# <swiftbar.hideAbout>true</swiftbar.hideAbout>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>
# <swiftbar.hideDisablePlugin>true</swiftbar.hideDisablePlugin>

export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

CMD="${HOTSPOT_MODE_BIN:-$HOME/.local/bin/hotspot-mode}"

status=$("$CMD" status 2>/dev/null || echo "off")

if [[ "$status" == on* ]]; then
    paused="${status#on}"
    paused="${paused# }"
    echo ":pause.circle.fill: | sfsize=14 sfcolor=orange"
    echo "---"
    echo "Hotspot mode ACTIVE"
    if [ -n "$paused" ]; then
        echo "Paused daemons: $paused | font=Menlo size=11"
    fi
    echo "---"
    echo "Resume sync (turn OFF) | shell=$CMD param0=off terminal=false refresh=true"
else
    echo ":circle.dotted: | sfsize=14"
    echo "---"
    echo "Hotspot mode inactive"
    echo "iCloud / CloudKit / file provider syncing normally."
    echo "---"
    echo "Pause sync (turn ON) | shell=$CMD param0=on terminal=false refresh=true"
fi

echo "---"
echo "Refresh | refresh=true"
