#!/usr/bin/env bash
# Independent representative search. A provisional exit remains unverified.
set -euo pipefail
export LC_ALL=C PILOT_SIDE=black PILOT_PRUNE=6 WDL_PIECES=6
umask 077
[[ $# == 3 && $3 =~ ^[0-3]$ ]]
: "${WDL:?local table directories required}"
out=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2";cd "$2"
awk -v r="$3" '(NR-1)%4==r{print NR, $1, $2}' "$d/batch31" >assigned
while read -r n key sign;do
    awk '/MemAvailable:/{ok=$2>43000000}END{exit !ok}' /proc/meminfo
    df -Pk . |awk 'END{exit !($4>182000000)}'
    rc=0
    PILOT_SIGN=$sign timeout -k 10 120 bash "$d/../../../../strike/ten-g3/pilot/run.sh" \
        "$out" "$key" "$n" 5 21300000 6000000 13 6 >"$n.out" 2>"$n.err" || rc=$?
    printf '%s\t%s\t%s\n' "$n" "$rc" "$key" >>results
    case "$rc" in 0|2|3|124) ;; *) exit "$rc";; esac
done <assigned
touch COMPLETE
