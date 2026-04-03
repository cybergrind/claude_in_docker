Our goal is to create docker container based on python 3.14 trixie that will have:
- claude installed inside
- docker cli, docker compose, everything to build docker containers

We should have script to run this container with mounted docker.sock, to run docker containers inside
We shuld mount all that required to have `claude` authorized inside docker with an actual account that we have right now authorized.

This script by default should be able to check if `claude -p` is running and authorized
This script should check if `claude` in interactive mode is authorized
