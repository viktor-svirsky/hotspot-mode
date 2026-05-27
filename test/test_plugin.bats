#!/usr/bin/env bats
# Tests for swiftbar/hotspot-mode.10s.sh.

load helpers

PLUGIN="$REPO_ROOT/swiftbar/hotspot-mode.10s.sh"

setup() {
    setup_sandbox
    cat > "$SANDBOX/cmd" <<'EOF'
#!/bin/sh
if [ "$1" = "status" ]; then
    cat "$SANDBOX_STATUS_FILE" 2>/dev/null || echo "off"
fi
EOF
    chmod +x "$SANDBOX/cmd"
    export SANDBOX_STATUS_FILE="$SANDBOX/status"
    export HOTSPOT_MODE_BIN="$SANDBOX/cmd"
}

teardown() { teardown_sandbox; }

set_status() { echo "$1" > "$SANDBOX_STATUS_FILE"; }

@test "off state: dotted-circle icon" {
    set_status "off"
    run "$PLUGIN"
    [ "$status" -eq 0 ]
    first=$(echo "$output" | head -1)
    [[ "$first" == ":circle.dotted:"* ]]
}

@test "off state: shows Pause sync action" {
    set_status "off"
    run "$PLUGIN"
    [[ "$output" == *"Hotspot mode inactive"* ]]
    [[ "$output" == *"Pause sync"* ]]
    [[ "$output" == *"param0=on"* ]]
}

@test "off state: no Resume action" {
    set_status "off"
    run "$PLUGIN"
    [[ "$output" != *"Resume sync"* ]]
}

@test "on state: orange pause icon" {
    set_status "on bird cloudd"
    run "$PLUGIN"
    [ "$status" -eq 0 ]
    first=$(echo "$output" | head -1)
    [[ "$first" == ":pause.circle.fill:"* ]]
    [[ "$first" == *"sfcolor=orange"* ]]
}

@test "on state: lists paused daemons" {
    set_status "on bird cloudd fileproviderd"
    run "$PLUGIN"
    [[ "$output" == *"Paused daemons: bird cloudd fileproviderd"* ]]
}

@test "on state: shows Resume action" {
    set_status "on bird"
    run "$PLUGIN"
    [[ "$output" == *"Resume sync"* ]]
    [[ "$output" == *"param0=off"* ]]
}

@test "on state with no daemon list still shows ACTIVE" {
    set_status "on"
    run "$PLUGIN"
    [[ "$output" == *"Hotspot mode ACTIVE"* ]]
    [[ "$output" != *"Paused daemons:"* ]]
}

@test "always emits Refresh action" {
    set_status "off"
    run "$PLUGIN"
    [[ "$output" == *"Refresh | refresh=true"* ]]
}

@test "menu separator follows title" {
    set_status "off"
    run "$PLUGIN"
    second=$(echo "$output" | sed -n 2p)
    [ "$second" = "---" ]
}

@test "falls back to off if backing command fails" {
    cat > "$SANDBOX/cmd" <<'EOF'
#!/bin/sh
exit 1
EOF
    chmod +x "$SANDBOX/cmd"
    run "$PLUGIN"
    [ "$status" -eq 0 ]
    [[ "$output" == *"Hotspot mode inactive"* ]]
}
