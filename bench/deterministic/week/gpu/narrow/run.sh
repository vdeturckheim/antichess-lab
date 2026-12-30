#!/usr/bin/env bash
# Build a verified Black strategy from batched, two-ply probes.
set -euo pipefail
export LC_ALL=C SCOUT_POLICY=counter128 SCOUT_PARENTS=0
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_MATERIAL JOIN_REOPEN
[[ $# == 7 ]] || { echo 'usage: run.sh BIN SERVICE CHOOSE ROOT WIDTH WAVES NEW_DIR' >&2;exit 2; }
w=$(realpath "$1");owner=$(realpath "$2");pick=$(realpath "$3")
root=$4;width=$5;waves=$6
[[ $waves =~ ^[1-9][0-9]*$ && $waves -le 120 ]]
mkdir "$7";cd "$7"
echo "$root" |"$w/check" --positions |awk '$3!="b"{exit 1}END{if(NR!=1)exit 1}'
: >expanded;: >scores;: >trees
children(){ "$w/check" --positions |"$w/expand" |cut -f1; }
for ((i=1;i<=waves;i++));do
    (( $(awk '/^MemAvailable:/{print $2}' /proc/meminfo) > ${MIN_RAM_KB:-29800000} ))||exit 6
    (( $(df -Pk .|awk 'NR==2{print $4}') > ${MIN_FREE_KB:-134000000} ))||exit 7
    mkdir "$i"
    "$pick" "$root" expanded scores "$width" >"$i/ready" 2>"$i/stats"
    if [[ ! -s "$i/ready" ]];then break;fi
    children <"$i/ready" |"$w/join" --safe >"$i/choices"
    children <"$i/choices" |"$w/join" --safe >"$i/children"
    cat "$i/ready" >>expanded
    if [[ -s "$i/children" ]];then
        "$w/check" --positions <"$i/children" |awk '$3!="b"{exit 1}{print $0"\t1"}' >"$i/tasks"
        "$w/scout" "$owner" "$w/check" "$w/bits" "$i/gpu" "${BUDGETS:-210000,1090000,4510000}" <"$i/tasks" >"$i/log"
        cat "$i/gpu/proofs.tsv" >>trees
        cat "$i/gpu/scores.tsv" >>scores
    fi
    touch "$i/DONE"
    echo "$i $(wc -l <expanded) $(wc -l <scores) $(wc -l <trees) $(cat "$i/stats")"
done
cat expanded <(cut -f1 scores) >paths
JOIN_SELECT=1 "$w/join" "$root" paths trees combined >gaps
if [[ -s combined/1.dag ]];then
    printf '%s\t1\n' "$root" >combined/manifest
    "$w/verify-dag" combined <combined/manifest >array
    "$w/verify-dag-bits" combined <combined/manifest |cmp - array
    awk -v k="$root" '$1!=k || $2!=1 || NF!=6{exit 1}END{if(NR!=1)exit 1}' array
    test ! -s gaps
    cat array
    touch VERIFIED
fi
touch COMPLETE
