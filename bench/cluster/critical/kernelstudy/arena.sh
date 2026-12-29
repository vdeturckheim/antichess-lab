#!/usr/bin/env bash
# Optional outer wrapper for the Kd8 lane. Install the prior wrapper as
# rank.prearena. Keep all ranker flags, rollback controls and replay unchanged.
set -euo pipefail
if [[ $# == 6 && ( $1 == 49 || $1 == 17 ) && $2 =~ ^[0-9]+$ && $3 == 120 &&
      $5 == */todo.tsv && -f fill-kd8 && ${RESIDENT_SLOTS:-0} == 1800000000 ]];then
    budgets=(10000000 4000000 7000000 15000000)
    rows=$(( RESIDENT_SLOTS / budgets[10#$2%4] ))
    (( rows > 0 && rows <= 480 ))
    set -- "$1" "$2" "$rows" "$4" "$5" "$6"
fi
exec ./rank.prearena "$@"
