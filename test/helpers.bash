# Bats helpers for hotspot-mode tests.

REPO_ROOT="${BATS_TEST_DIRNAME}/.."

setup_sandbox() {
    SANDBOX="$(mktemp -d -t hotspot-mode-test)"
    export SANDBOX
    export HOTSPOT_MODE_STATE_FILE="$SANDBOX/state"
    export MOCK_LOG="$SANDBOX/calls.log"
    export RUNNING_FILE="$SANDBOX/running"
    : > "$MOCK_LOG"
    : > "$RUNNING_FILE"
}

teardown_sandbox() {
    [ -n "${SANDBOX:-}" ] && [ -d "$SANDBOX" ] && rm -rf "$SANDBOX"
}

# Install a fake killall: logs invocations, returns 0 if target is in $RUNNING_FILE,
# else 1 (mimicking killall's "No matching processes" exit code).
install_mock_killall() {
    local mock="$SANDBOX/killall-mock"
    cat > "$mock" <<EOF
#!/bin/sh
# Args: -STOP|-CONT <name>
signal="\$1"
name="\$2"
echo "killall \$signal \$name" >> "$MOCK_LOG"
if grep -qx "\$name" "$RUNNING_FILE" 2>/dev/null; then
    exit 0
else
    exit 1
fi
EOF
    chmod +x "$mock"
    export HOTSPOT_MODE_KILLALL="$mock"
}

# Install a fake sudo: logs the command, returns 0 if $SUDOERS_OK is set,
# else 1 (mimicking "a password is required").
install_mock_sudo() {
    local mock="$SANDBOX/sudo-mock"
    cat > "$mock" <<EOF
#!/bin/sh
echo "sudo \$*" >> "$MOCK_LOG"
[ -f "$SANDBOX/sudoers_ok" ] && exit 0
exit 1
EOF
    chmod +x "$mock"
    export HOTSPOT_MODE_SUDO="$mock"
}

allow_sudo()  { : > "$SANDBOX/sudoers_ok"; }
deny_sudo()   { rm -f "$SANDBOX/sudoers_ok"; }

mark_running() { printf '%s\n' "$@" > "$RUNNING_FILE"; }

assert_called() {
    local pattern="$1"
    if ! grep -qF "$pattern" "$MOCK_LOG"; then
        echo "expected log entry: $pattern" >&2
        echo "actual:" >&2
        cat "$MOCK_LOG" >&2
        return 1
    fi
}

assert_not_called() {
    local pattern="$1"
    if grep -qF "$pattern" "$MOCK_LOG"; then
        echo "unexpected log entry: $pattern" >&2
        cat "$MOCK_LOG" >&2
        return 1
    fi
}
