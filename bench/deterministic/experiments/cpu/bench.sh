#!/usr/bin/env bash
# Run from a private build directory created by make.sh and relative.sh.
set -euo pipefail
if [[ ${1:-} == run ]];then
    i=$2
    profile=$3
    solver=v2/weighted
    case "$profile" in
        B) solver=v1/base;;
        D*) solver=v1/weighted;;
    esac
    id="$dest/$i-$profile"
    IFS=$'\t' read -r key fen < <(sed -n "$i"p "$dest/tasks")
    ulimit -v 2200000
    start=$EPOCHREALTIME
    env -u REPACK -u ORDER_MOVE TARGET_COLOR=white BLACK_DEPTH=96 DISCOUNT="${profile#D}" \
        "$solver" "$cap" 18 6 0 "$id.json" <<<"$fen" >"$id.csv" 2>"$id.log"
    if [[ -s $id.json ]]; then
        { printf '%s\t' "$key";cat "$id.json"; } | v1/check >"$id.ok"
        IFS=, read -r result nodes _ <"$id.csv"
        [[ $result == win ]]
        awk -F'\t' -v key="$key" -v nodes="$nodes" 'NR!=1||$1!=key||$2!=1||$3!=nodes{exit 1} END{if(NR!=1)exit 1}' "$id.ok"
    else
        grep -qE '^(unknown|rejected),0,' "$id.csv"
    fi
    printf '%s %s\n' "$start" "$EPOCHREALTIME" >"$id.timing"
    exit
fi
[[ $# -ge 4 ]] || { echo 'usage: bench.sh KEYS OUTPUT-DIR SLOTS PROFILE...';exit 2; }
self=$(realpath "$0")
export LC_ALL=C dest=$2 cap=$3
declare -A seen
for p in "${@:4}"; do
    [[ $p =~ ^(B|D[23]|[1-9]|1[0-6])$ && ! ${seen[$p]+yes} ]]
    seen[$p]=yes
done
mkdir -- "$dest"
v1/check --positions <"$1" >"$dest/tasks"
shift 3
n=$(wc -l <"$dest/tasks")
for ((i=1;i<=n;i++));do
    if ((i%2));then
        for p in "$@";do echo "$i $p";done
    else
        for ((j=$#;j>=1;j--));do echo "$i ${!j}";done
    fi
done >"$dest/order"
xargs -n2 -P2 bash "$self" run <"$dest/order"
printf 'key,profile,slots,result,nodes,expanded,used,generated,hits,search_s,local_s,pn,dn,excluded,through_replay_s\n' >"$dest/results.csv"
while read -r i profile;do
    id="$dest/$i-$profile"
    key=$(sed -n "$i"p "$dest/tasks" |cut -f1)
    elapsed=$(awk '{printf "%.6f",$2-$1}' "$id.timing")
    printf '%s,%s,%s,%s,%s\n' "$key" "$profile" "$cap" "$(cat "$id.csv")" "$elapsed"
done <"$dest/order" >>"$dest/results.csv"
