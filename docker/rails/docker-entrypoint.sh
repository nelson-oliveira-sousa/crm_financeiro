#!/bin/bash
set -e

# Remove server.pid se existir (Evita erro "A server is already running")
if [ -f tmp/pids/server.pid ]; then
  rm tmp/pids/server.pid
fi

# Executa o comando passado pelo Docker
exec "$@"