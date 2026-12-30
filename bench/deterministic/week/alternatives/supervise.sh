#!/usr/bin/env bash
# All dates are Unix seconds. One supervisor per local shard.
set -euo pipefail
umask 077
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
mkdir -p "$3"
base=$(realpath "$3")
rank=$4
end=$5
[[ $rank =~ ^[0-3]$ && $end =~ ^[0-9]+$ ]]
exec 8>"$base/supervisor.lock"
flock -n 8
while [[ ! -e $base/STOP ]];do
    left=$((end-$(date +%s)-30))
    if ((left<60));then break;fi
    rc=0
    timeout -k 20 "${left}s" nice -n14 bash "$p/renew.sh" "$w" "$owner" "$base" "$rank" "$end" 8>&- || rc=$?
    echo "worker exit $rc $(date +%s)"
    if ((rc==0||rc==124||rc==137));then break;fi
    sleep 90
done
