#!/usr/bin/env bats
# Tests for bin/hotspot-mode.

load helpers

SCRIPT="$REPO_ROOT/bin/hotspot-mode"

setup() {
    setup_sandbox
    install_mock_killall
    install_mock_sudo
    # Default: no sudoers configured -> system features no-op.
    deny_sudo
}

teardown() { teardown_sandbox; }

@test "status: no state file -> off" {
    run "$SCRIPT" status
    [ "$status" -eq 0 ]
    [ "$output" = "off" ]
}

@test "status: empty state file -> on (no list)" {
    : > "$HOTSPOT_MODE_STATE_FILE"
    run "$SCRIPT" status
    [ "$status" -eq 0 ]
    [ "$output" = "on" ]
}

@test "status: state file with daemons -> on <list>" {
    printf 'bird\ncloudd\n' > "$HOTSPOT_MODE_STATE_FILE"
    run "$SCRIPT" status
    [ "$status" -eq 0 ]
    [ "$output" = "on bird cloudd" ]
}

@test "status: no argument defaults to status" {
    run "$SCRIPT"
    [ "$status" -eq 0 ]
    [ "$output" = "off" ]
}

@test "on: sends SIGSTOP to each configured daemon" {
    mark_running bird cloudd fileproviderd itunescloudd
    run "$SCRIPT" on
    [ "$status" -eq 0 ]
    assert_called "killall -STOP bird"
    assert_called "killall -STOP cloudd"
    assert_called "killall -STOP fileproviderd"
    assert_called "killall -STOP itunescloudd"
}

@test "on: only records daemons that were actually running" {
    mark_running bird cloudd
    # fileproviderd and itunescloudd are not running; killall mock returns 1.
    run "$SCRIPT" on
    [ "$status" -eq 0 ]
    [ -f "$HOTSPOT_MODE_STATE_FILE" ]
    grep -qx "bird" "$HOTSPOT_MODE_STATE_FILE"
    grep -qx "cloudd" "$HOTSPOT_MODE_STATE_FILE"
    ! grep -qx "fileproviderd" "$HOTSPOT_MODE_STATE_FILE"
}

@test "on: announces paused daemons in stdout" {
    mark_running bird
    run "$SCRIPT" on
    [[ "$output" == *"hotspot-mode: ON"* ]]
    [[ "$output" == *"bird"* ]]
}

@test "on: when nothing is running -> empty state, friendly message" {
    # RUNNING_FILE is empty; every killall returns 1. sudo also denied.
    run "$SCRIPT" on
    [ "$status" -eq 0 ]
    [ -f "$HOTSPOT_MODE_STATE_FILE" ]
    [ ! -s "$HOTSPOT_MODE_STATE_FILE" ]
    [[ "$output" == *"nothing to pause"* ]]
}

@test "off: sends SIGCONT to daemons in state file" {
    mark_running bird cloudd fileproviderd itunescloudd
    printf 'bird\ncloudd\n' > "$HOTSPOT_MODE_STATE_FILE"
    run "$SCRIPT" off
    [ "$status" -eq 0 ]
    assert_called "killall -CONT bird"
    assert_called "killall -CONT cloudd"
}

@test "off: removes state file" {
    printf 'bird\n' > "$HOTSPOT_MODE_STATE_FILE"
    mark_running bird
    run "$SCRIPT" off
    [ "$status" -eq 0 ]
    [ ! -f "$HOTSPOT_MODE_STATE_FILE" ]
}

@test "off: belt+suspenders CONTs all known daemons even if state missing" {
    mark_running bird cloudd fileproviderd itunescloudd
    [ ! -f "$HOTSPOT_MODE_STATE_FILE" ]
    run "$SCRIPT" off
    [ "$status" -eq 0 ]
    assert_called "killall -CONT bird"
    assert_called "killall -CONT cloudd"
    assert_called "killall -CONT fileproviderd"
    assert_called "killall -CONT itunescloudd"
}

@test "off: idempotent when nothing to resume" {
    [ ! -f "$HOTSPOT_MODE_STATE_FILE" ]
    run "$SCRIPT" off
    [ "$status" -eq 0 ]
    [[ "$output" == *"hotspot-mode: OFF"* ]]
}

@test "respects HOTSPOT_MODE_DAEMONS override" {
    mark_running customd
    HOTSPOT_MODE_DAEMONS="customd" run "$SCRIPT" on
    [ "$status" -eq 0 ]
    assert_called "killall -STOP customd"
    assert_not_called "killall -STOP bird"
}

@test "unknown subcommand exits non-zero with usage" {
    run "$SCRIPT" bogus
    [ "$status" -ne 0 ]
    [[ "$output" == *"usage:"* ]]
}

@test "round trip: on then off restores state and exits clean" {
    mark_running bird cloudd
    run "$SCRIPT" on
    [ "$status" -eq 0 ]
    [ -f "$HOTSPOT_MODE_STATE_FILE" ]
    run "$SCRIPT" off
    [ "$status" -eq 0 ]
    [ ! -f "$HOTSPOT_MODE_STATE_FILE" ]
}

# --- system feature tests (TM + Spotlight via sudo) ---

@test "on: system features no-op when sudo denied" {
    mark_running bird
    deny_sudo
    run "$SCRIPT" on
    [ "$status" -eq 0 ]
    [[ "$output" != *"system:"* ]]
    ! grep -q "^system " "$HOTSPOT_MODE_STATE_FILE"
}

@test "on: engages system features when sudoers allows" {
    mark_running bird
    allow_sudo
    run "$SCRIPT" on
    [ "$status" -eq 0 ]
    [[ "$output" == *"system: tm spotlight"* ]]
    assert_called "sudo -n /usr/bin/tmutil disable"
    assert_called "sudo -n /usr/bin/mdutil -a -i off"
    grep -qx "system tm" "$HOTSPOT_MODE_STATE_FILE"
    grep -qx "system spotlight" "$HOTSPOT_MODE_STATE_FILE"
}

@test "off: reverses system features recorded in state" {
    allow_sudo
    printf 'bird\nsystem tm\nsystem spotlight\n' > "$HOTSPOT_MODE_STATE_FILE"
    mark_running bird
    run "$SCRIPT" off
    [ "$status" -eq 0 ]
    assert_called "sudo -n /usr/bin/tmutil enable"
    assert_called "sudo -n /usr/bin/mdutil -a -i on"
}

@test "status: includes system features inline with daemons" {
    printf 'bird\ncloudd\nsystem tm\nsystem spotlight\n' > "$HOTSPOT_MODE_STATE_FILE"
    run "$SCRIPT" status
    [ "$status" -eq 0 ]
    [ "$output" = "on bird cloudd tm spotlight" ]
}

@test "respects HOTSPOT_MODE_SYSTEM_FEATURES override" {
    mark_running bird
    allow_sudo
    HOTSPOT_MODE_SYSTEM_FEATURES="tm" run "$SCRIPT" on
    [ "$status" -eq 0 ]
    assert_called "sudo -n /usr/bin/tmutil disable"
    assert_not_called "sudo -n /usr/bin/mdutil"
}

@test "round trip with system features: state -> empty after off" {
    mark_running bird
    allow_sudo
    run "$SCRIPT" on
    [ "$status" -eq 0 ]
    grep -qx "system tm" "$HOTSPOT_MODE_STATE_FILE"
    run "$SCRIPT" off
    [ "$status" -eq 0 ]
    [ ! -f "$HOTSPOT_MODE_STATE_FILE" ]
}
