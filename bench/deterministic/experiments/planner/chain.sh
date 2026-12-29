#!/usr/bin/env bash
# Run a bounded series of follow-ups, each two plies deeper. Inputs are
# frozen at each transition. Use a dedicated new work directory.
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
prev=$(realpath "$2")
end=$4
lane=${5:-}
if [[ -n $lane ]];then lane=$(realpath "$lane");fi
export STEPS=${STEPS:-40}
depth=${LAYERS:-6}
[[ $end =~ ^[0-9]+$ && $depth =~ ^[1-9][0-9]*$ && $STEPS =~ ^[1-9][0-9]*$ ]]
mkdir -- "$3"
cd "$3"
for ((i=1;i<=depth;++i));do
    left=$((end-$(date +%s)))
    ((left>180)) || break
    [[ ! -e STOP && ( -z $lane || ! -e $lane/STOP48 ) ]] || break
    if [[ -n $lane ]];then
        (( $(df -Pk .|awk 'END{print $4}')>130000000 )) || break
        (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)>40000000 )) || break
    fi
    level=$PWD/layer.$i
    echo "layer $i $(date +%s)"
    timeout -k 5 "$((left-15))" bash "$p/deepen.sh" "$b" "$prev" "$level" || {
        rc=$?
        if ((rc==3));then break;fi
        exit "$rc"
    }
    (cd "$level"; bash "$p/run.sh" "$b" "$end" "$lane")
    [[ ! -e $level/STOP && -e $level/step.1/COMPLETE ]] || break
    prev=$level
done
echo "done $(date +%s)"
