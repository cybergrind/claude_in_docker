#!/usr/bin/env bash
set -euo pipefail

PASS=0
FAIL=0

check() {
    local name="$1"
    shift
    if timeout 10 "$@" > /dev/null 2>&1; then
        echo "PASS: $name"
        PASS=$((PASS + 1))
    else
        echo "FAIL: $name"
        FAIL=$((FAIL + 1))
    fi
}

echo "=== Claude-in-Docker Auth Check ==="
echo

# Docker checks
check "Docker CLI available" docker version --format '{{.Client.Version}}'
check "Docker socket accessible" docker ps --format '{{.ID}}'
check "Docker Compose available" docker compose version

# Claude pipe mode
echo
echo "Testing claude -p (pipe mode)..."
output=$(claude -p "Reply with exactly: AUTH_OK" 2>&1) || true
if echo "$output" | grep -q "AUTH_OK"; then
    echo "PASS: claude -p is authorized and working"
    PASS=$((PASS + 1))
else
    echo "FAIL: claude -p authorization failed"
    echo "Output: $output"
    FAIL=$((FAIL + 1))
fi

# Claude interactive mode
echo
echo "Testing claude interactive mode..."
output=$(echo "/exit" | timeout 15 claude 2>&1) || true
if echo "$output" | grep -qi "error.*auth\|unauthorized\|not authenticated\|login required"; then
    echo "FAIL: claude interactive mode has auth issues"
    echo "Output: $output"
    FAIL=$((FAIL + 1))
else
    echo "PASS: claude interactive mode is authorized"
    PASS=$((PASS + 1))
fi

echo
echo "=== Results: $PASS passed, $FAIL failed ==="
exit "$FAIL"
