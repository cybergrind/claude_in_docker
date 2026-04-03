# How to Run Claude in Docker

## Prerequisites

- Docker installed on the host
- Claude CLI installed and authenticated on the host (`claude` command works)
- Docker socket at `/var/run/docker.sock`

## What's Inside the Container

- Python 3.14 (Debian trixie)
- Claude CLI binary (copied from host at build time)
- Docker CLI + Docker Compose plugin (can build/run containers via mounted socket)
- uv (Python package manager)
- git, curl, strace

## Files That Must Be Mounted

Claude needs two files from the host to be authorized inside the container:

| Host Path | Container Path | Why |
|---|---|---|
| `~/.claude/.credentials.json` | `/home/claude/.claude/.credentials.json` | OAuth tokens (access + refresh) |
| `~/.claude.json` | `/home/claude/.claude.json` | App state: `hasCompletedOnboarding`, `oauthAccount`, etc. Without this, interactive mode shows the login/onboarding screen instead of the prompt |

Both are mounted **read-write** so Claude can refresh expired OAuth tokens.

Additionally, the Docker socket is mounted so the container can build and run other containers:

| Host Path | Container Path |
|---|---|
| `/var/run/docker.sock` | `/var/run/docker.sock` |

The container user is added to the docker socket's group via `--group-add`.

## Usage

### Quick start (interactive shell)

```bash
./run.sh
# Inside the container:
claude
```

### Run auth checks

```bash
./run.sh --check
```

Verifies:
- Docker CLI available
- Docker socket accessible
- Docker Compose available
- `claude -p` (pipe mode) authorized
- `claude` interactive mode authorized

### Build only (no run)

```bash
./run.sh --build
```

### Pass a command

```bash
./run.sh claude -p "hello"
```

## How run.sh Works

1. Resolves the Claude binary path from `~/.local/share/claude/versions/<version>`
2. Copies it into the build context (cleaned up on exit via trap)
3. Builds the Docker image with host UID/GID so file permissions match
4. Runs the container with the mounts and group membership described above

## Troubleshooting

### Interactive `claude` shows login screen

The `~/.claude.json` file is missing or not mounted. This file contains `hasCompletedOnboarding` and `oauthAccount` fields that interactive mode checks before showing the prompt. Pipe mode (`claude -p`) does not require this file.

### `docker ps` hangs inside the container

The container user doesn't have permission to access the Docker socket. Check that `--group-add` matches the GID of `/var/run/docker.sock` on the host:

```bash
stat -c '%g' /var/run/docker.sock
```

### OAuth token expired

The credentials file must be mounted read-write (no `:ro` suffix) so Claude can write back refreshed tokens. The access token has a limited lifetime; the refresh token is used to get a new one.

### Debugging with strace

strace is included in the image. Run the container with `--cap-add=SYS_PTRACE`:

```bash
docker run --rm --cap-add=SYS_PTRACE ... claude-in-docker \
    strace -f -e trace=openat,connect claude -p "test"
```

Key paths Claude accesses:
- `~/.claude/.credentials.json` -- OAuth tokens
- `~/.claude.json` -- app state (onboarding, account info)
- `~/.claude/backups/` -- settings backups
- `~/.claude/sessions/` -- session state
- `~/.claude/projects/` -- per-project conversation history

## Gotcha: bash arithmetic with `set -e`

If writing shell scripts that count with `(( var++ ))`: when `var` is 0, `(( 0++ ))` returns exit code 1 (the expression evaluates to 0, which is falsy). Under `set -e` this kills the script. Use `var=$((var + 1))` instead.
