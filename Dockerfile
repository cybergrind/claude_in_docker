FROM python:3.14-trixie

# System packages
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl gnupg git strace \
    && rm -rf /var/lib/apt/lists/*

# Docker CLI (static binary)
RUN curl -fsSL https://download.docker.com/linux/static/stable/x86_64/docker-27.5.1.tgz \
    | tar xz --strip-components=1 -C /usr/local/bin/ docker/docker

# Docker Compose plugin
RUN mkdir -p /usr/local/lib/docker/cli-plugins \
    && curl -fsSL -o /usr/local/lib/docker/cli-plugins/docker-compose \
       "https://github.com/docker/compose/releases/download/v2.35.1/docker-compose-linux-x86_64" \
    && chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

# uv
COPY --from=ghcr.io/astral-sh/uv:latest /uv /usr/local/bin/uv

# Claude CLI binary
COPY claude-binary /usr/local/bin/claude
RUN chmod +x /usr/local/bin/claude

# Auth check script
COPY scripts/check_auth.sh /usr/local/bin/check_auth.sh
RUN chmod +x /usr/local/bin/check_auth.sh

# Non-root user
ARG USER_UID=1000
ARG USER_GID=1000
RUN groupadd -g ${USER_GID} claude \
    && useradd -m -u ${USER_UID} -g ${USER_GID} -s /bin/bash claude

USER claude
WORKDIR /home/claude
RUN mkdir -p /home/claude/.claude

CMD ["bash"]
