#!/usr/bin/env bash
# Install as rank.native, with the compiled selector as rank.policy.
# Use only in a worker with a fixed four-wave schedule and a private history.
set -euo pipefail
if [[ $5 == */todo.tsv && -s spare-runs/tried && ! -e retry.stop ]]; then
  set -- "$@" waves spare-runs/tried parent
fi
if [[ -x ./rank.fast && ! -e fast.stop ]];then
  if ./rank.fast "$@" >rank.fast.tmp;then
    cat rank.fast.tmp
    rm rank.fast.tmp
    exit 0
  fi
  rm -f rank.fast.tmp
  echo "fast ranking failed, retrying reference" >&2
fi
exec ./rank.policy "$@"
