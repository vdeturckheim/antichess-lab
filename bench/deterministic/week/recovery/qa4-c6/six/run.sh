#!/usr/bin/env bash
# Small disjoint pilot over the frozen 15...f4 schedule.
set -euo pipefail
export LC_ALL=C PILOT_PRUNE=6 WDL_PIECES=6
case ${CUT:-5} in
    5) sides=(black white); args=(5 34700000 43000000 13 6);;
    4) sides=(black); args=(4 39500000 55000000 14 4);;
    *) exit 2;;
esac
[[ $# == 3 && $3 =~ ^[0-3]$ ]]
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2";cd "$2"
awk -v r="$3" '(NR-1)%4==r{print NR,$1}' "$d/keys" >job
if [[ ${CUT:-5} == 4 ]];then sed -i '/^6 /d' job;fi
for s in "${sides[@]}";do
    export PILOT_SIDE=$s PILOT_SIGN=1
    if [[ $s == white ]];then export PILOT_SIGN=-1;fi
    while read -r n k;do
        rc=0
        timeout -k10 175 bash "$d/../../strike/ten-g3/pilot/run.sh" "$w" "$k" "$s$n" "${args[@]}" >"$s$n.out" 2>"$s$n.err" ||rc=$?
        [[ $rc =~ ^(0|2|3|124)$ ]] ||exit "$rc"
        msg=$(head -1 "$s$n/pilot.log")
        printf '%s\t%s\t%s\t%s\t%s\n' "$3" "$n" "$s" "$rc" "$msg" >>results
    done <job
done
touch COMPLETE
