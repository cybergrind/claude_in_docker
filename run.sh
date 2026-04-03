#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE_NAME="claude-in-docker"
CONTAINER_NAME="claude-docker"
DOCKER_SOCK="/var/run/docker.sock"

# Resolve Claude binary from host
CLAUDE_VERSION=$(claude --version 2>/dev/null | awk '{print $1}')
CLAUDE_BINARY="$HOME/.local/share/claude/versions/$CLAUDE_VERSION"

if [[ ! -f "$CLAUDE_BINARY" ]]; then
    echo "Error: Claude binary not found at $CLAUDE_BINARY"
    exit 1
fi

# Detect host IDs
HOST_UID="$(id -u)"
HOST_GID="$(id -g)"
DOCKER_GID="$(stat -c '%g' "$DOCKER_SOCK")"

# Copy binary to build context
echo "Copying Claude $CLAUDE_VERSION binary to build context..."
cp "$CLAUDE_BINARY" "$SCRIPT_DIR/claude-binary"
trap 'rm -f "$SCRIPT_DIR/claude-binary"' EXIT

# Build image
echo "Building image..."
docker build \
    --build-arg USER_UID="$HOST_UID" \
    --build-arg USER_GID="$HOST_GID" \
    -t "$IMAGE_NAME" "$SCRIPT_DIR"

# Common docker run args
RUN_ARGS=(
    --rm
    --name "$CONTAINER_NAME"
    -v "$DOCKER_SOCK:/var/run/docker.sock"
    -v "$HOME/.claude/.credentials.json:/home/claude/.claude/.credentials.json"
    -v "$HOME/.claude.json:/home/claude/.claude.json"
    --group-add "$DOCKER_GID"
)

case "${1:-}" in
    --check)
        echo
        echo "Running auth checks..."
        docker run "${RUN_ARGS[@]}" "$IMAGE_NAME" check_auth.sh
        ;;
    --build)
        echo "Build complete."
        ;;
    *)
        docker run -it "${RUN_ARGS[@]}" "$IMAGE_NAME" "$@"
        ;;
esac
