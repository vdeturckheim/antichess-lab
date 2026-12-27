#!/usr/bin/env bash
# Common absolute start/end times across all four ranks, in epoch seconds.
set -euo pipefail
rank=$1
start=$2
until_epoch=$3
exec 7>loop.lock
flock -n 7
for ((t=start,i=0;t+300<until_epoch;t+=1200,i++));do
    [[ ! -e STOP ]] || exit 0
    delay=$((t-$(date +%s)))
    if ((delay>0));then sleep "$delay";fi
    (( $(date +%s)<=t+45 )) || continue
    [[ ! -e STOP ]] || exit 0
    echo "round $i $(date +%s)"
    timeout 300 bash round.sh "$rank" "$((36700+i))" || echo "round $i incomplete"
done
