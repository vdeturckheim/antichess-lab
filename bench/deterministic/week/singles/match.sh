#!/usr/bin/env bash
# Paired budget screen on live hardware. One independent GPU job and two
# CPU workers per machine. Neither can use the other's new evidence.
set -euo pipefail
umask 077
export LC_ALL=C SCOUT_PARENTS=0 SCOUT_POLICY=counter128
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
slots=${SLOTS:-4000000}
[[ ! -e cpu && ! -e cuda && ! -e isolated.db ]]
awk '$3<=3{print $1}' pending.tsv|sort -u >test.keys
[[ -s test.keys ]]
"$w/check" --positions <test.keys |awk '{print $0"\t1"}' >test.tasks
run(){
    local label=$1
    shift
    /usr/bin/time -f '%e %U %S %M' -o "$label.time" nice -n13 "$@" >"$label.log" 2>&1
}
export CAP=$slots JOBS=${JOBS:-2} TARGET=1 PROFILE=16 SCALE=4
run cpu bash "$p/../reply/query.sh" "$w" "$PWD/isolated.db" test.keys cpu &
worker=$!
rc=0
run cuda "$w/scout" "$owner" "$w/check" "$w/bits" cuda "$slots" <test.tasks || rc=1
wait "$worker" || rc=1
if ((rc));then tail -3 cpu.log;tail -3 cuda.log;exit 1;fi
test -f cpu/COMPLETE && test -f cuda/COMPLETE
cat cpu/counts cuda/rounds.tsv cpu.time cuda.time
touch SCREENED
