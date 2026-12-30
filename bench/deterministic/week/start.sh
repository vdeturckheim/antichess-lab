#!/usr/bin/env bash
# Invoke from the private state directory. The hard cutoff covers descendants.
set -euo pipefail
umask 077
src=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
focus=$(realpath "$2")
until=$3
[[ $until =~ ^[0-9]+$ && -d current ]]
exec 7>supervisor.lock
flock -n 7
while [[ ! -e STOP && ! -e "$w/STOP" ]];do
    budget=$((until-$(date +%s)-30))
    ((budget>100)) || break
    rc=0
    timeout -k 20 "${budget}s" nice -n10 bash "$src/coordinator.sh" "$w" "$focus" "$until" 7>&- || rc=$?
    echo "controller exit $rc $(date +%s)"
    if ((rc==0 || rc==124 || rc==137));then break;fi
    sleep 45
done
