#!/usr/bin/env bash
# Start two independent trials from the identical list of histories.
# Requires a running resident CUDA service and the two LEAF_* paths.
set -euo pipefail
umask 077
export LC_ALL=C SCOUT_PARENTS=0 RESIDENT_SLOTS=${RESIDENT_SLOTS:-1800000000}
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
rank=$3
[[ $rank =~ ^[0-3]$ && ! -e cpu && ! -e cuda && ! -e local.db ]]
case $4 in
    opening)
        export CAP=12000000 PROFILE=16 SCOUT_POLICY=counter128
        bash "$p/seed.sh" "$w" |cut -f1 >all;;
    deep)
        export CAP=32000000 PROFILE=14 SCOUT_POLICY=material128
        bash "$p/../singles/select.sh" "$w" >all;;
    *) exit 1;;
esac
awk -v r="$rank" '(NR-1)%4==r' all|sort >keys
"$w/check" --positions <keys|awk '{print $0"\t1"}' >tasks
export JOBS=2 SCALE=4 TARGET=1
/usr/bin/time -f '%e %U %S %M' -o cpu.time nice -n14 bash "$p/../reply/query.sh" "$w" "$PWD/local.db" keys cpu >cpu.log 2>&1 &
worker=$!
rc=0
/usr/bin/time -f '%e %U %S %M' -o cuda.time nice -n14 "$w/scout" "$owner" "$w/check" "$w/bits" cuda "$CAP" <tasks >gpu.log 2>&1 || rc=1
wait "$worker" || rc=1
if ((rc));then tail -3 cpu.log;tail -3 gpu.log;exit 1;fi
test -f cpu/COMPLETE && test -f cuda/COMPLETE
cat cpu/counts cuda/rounds.tsv cpu.time cuda.time
