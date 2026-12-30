#!/usr/bin/env bash
# On a GB10 with a running 1.8B-slot service. Monitor whole-host load
# including unrelated jobs. Only the monitor we launch is stopped here.
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
out=$(realpath -m "$3")
id=$4
rank=$(printf %s ABCD |awk -v id="$id" '{print index($1,id)-1}')
[[ $id =~ ^[ABCD]$ ]]
d=$p/match/$id
mkdir "$out"
root=$(<"$p/data/anchor")
cd "$out"
monitor=
stop_monitor(){
    if [[ -n $monitor ]];then
        kill "$monitor" 2>/dev/null || true
        wait "$monitor" || true
        monitor=
    fi
}
trap stop_monitor EXIT
run(){
    local mode=$1 threads=$2 name=$1$2
    mkdir "$name"
    cp "$d/keys.tsv" "$name/jobs"
    head -1 /proc/stat >"$name/before"
    awk '/^MemAvailable:/{print $2}' /proc/meminfo >"$name/memory"
    nvidia-smi --query-gpu=utilization.gpu,power.draw,clocks.sm --format=csv,noheader,nounits --loop-ms=500 >"$name/gpu.csv" &
    monitor=$!
    bash "$p/node.sh" work "$w" "$out" "$owner" "$name" black "$mode" 32000000 "$root" "$rank" 4 "$threads"
    stop_monitor
    head -1 /proc/stat >"$name/after"
    awk '/^MemAvailable:/{print $2}' /proc/meminfo >>"$name/memory"
    for lane in cpu cuda;do
        gzip -dc "$d/$lane.gz"|cmp - "$name"/work.*/"$lane"
    done
    printf '%s ' "$name"
    cat "$name/metrics"
}
if [[ ${5:-first} == more || ${5:-first} == reverse ]];then
    order=$rank
    if [[ $5 == reverse ]];then order=$((rank+1));fi
    if ((order%2));then run parallel 8;run parallel 10
    else run parallel 10;run parallel 8;fi
else
    if ((rank%2));then run both 3;run parallel 3
    else run parallel 3;run both 3;fi
    run parallel 6
fi
