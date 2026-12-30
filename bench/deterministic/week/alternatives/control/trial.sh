#!/usr/bin/env bash
# Same seven Black moves, same search limits, fresh books on each worker.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0 CAP=12000000 PROFILE=16 SCOUT_POLICY=counter128
export JOBS=1 SCALE=4 TARGET=1
[[ $# == 4 && $3 =~ ^[0-3]$ ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
mkdir "$4";cd "$4"
printf '%s\n' x{c2c4,e2e3}{b8c6,c7c5,c7c6,g7g6,g7g5,e7e6,a7a6} >starts
"$w/check" --positions <starts|"$w/expand"|cut -f1 |sort >all
awk -v r="$3" '(NR-1)%4==r' all >keys
"$w/check" --positions <keys|awk '$3!="b"{exit 1}{print $0"\t1"}' >tasks
/usr/bin/time -f '%e %U %S %M' -o cpu.time bash "$d/../../reply/query.sh" "$w" "$PWD/local.db" keys cpu >cpu.log 2>&1 &
worker=$!
/usr/bin/time -f '%e %U %S %M' -o cuda.time "$w/scout" "$owner" "$w/check" "$w/bits" cuda "$CAP" <tasks >gpu.log 2>&1
wait "$worker"
test -f cpu/COMPLETE && test -f cuda/COMPLETE
touch COMPLETE
