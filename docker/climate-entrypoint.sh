#!/bin/bash
# Entrypoint of the open-prom-climate image (docker/Dockerfile.climate): sets the MAGICC environment that
# climate-assessment otherwise reads from its .env file, then runs the command.
set -e

# MAGICC7 binary: first */bin/magicc found in the mounted /inputs folder.
if [ -z "${MAGICC_EXECUTABLE_7:-}" ] && [ -d /inputs ]; then
  exe=$(find /inputs -type f -name magicc -path '*/bin/*' 2>/dev/null | head -n 1)
  if [ -n "$exe" ]; then
    export MAGICC_EXECUTABLE_7="$exe"
  fi
fi
export MAGICC_WORKER_ROOT_DIR="${MAGICC_WORKER_ROOT_DIR:-/tmp/magicc-workers}"
export MAGICC_WORKER_NUMBER="${MAGICC_WORKER_NUMBER:-$(nproc)}"
mkdir -p "$MAGICC_WORKER_ROOT_DIR"

exec "$@"
