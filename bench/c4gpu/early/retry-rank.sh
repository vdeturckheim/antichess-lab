#!/usr/bin/env bash
# Install as rank.native, with the compiled selector as rank.policy.
# Use only in a worker with a fixed four-wave schedule and a private history.
set -euo pipefail
if [[ $5 == */todo.tsv && -s spare-runs/tried && ! -e retry.stop ]]; then
  exec ./rank.policy "$@" waves spare-runs/tried parent
fi
exec ./rank.policy "$@"
