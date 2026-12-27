#!/usr/bin/env bash
# Private worker directory, generated non-sharing batch executable.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat >"$tmp/tasks"
if ! SCORES="$tmp/db" ./search.db "$@" <"$tmp/tasks" >"$tmp/output";then
  ./plain "$@" <"$tmp/tasks"
  exit
fi
# Never feed rejected proofs back to the ranker as solved estimates.
awk 'NR==FNR{if(!$5&&(!$2||!$3))retry[$1]=1;next}$1 in retry' "$tmp/db" "$tmp/tasks" >"$tmp/retry"
if [[ -s $tmp/retry ]];then
  SCORES="$tmp/second" ./plain "$@" <"$tmp/retry" >&2
  awk 'NR==FNR{val[$1]=$0;next}{print ($1 in val?val[$1]:$0)}' "$tmp/second" "$tmp/db" >"$SCORES"
else
  cp "$tmp/db" "$SCORES"
fi
cat "$tmp/output"
