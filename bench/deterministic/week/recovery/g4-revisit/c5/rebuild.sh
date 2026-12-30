#!/usr/bin/env bash
# Optional regeneration from the small sibling DAGs and the pilot plans.
# This depends on local table coverage. Use replay.sh for offline checking.
set -euo pipefail
export LC_ALL=C PILOT_SIDE=black PILOT_SIGN=1 WDL_PIECES=6 PILOT_PRUNE=6
[[ $# == 3 && -n ${WDL:-} ]] || { echo 'usage: WDL=... rebuild.sh WEEK_BIN PILOT_BIN NEW_OUT' >&2;exit 1; }
w=$(realpath "$1")
p=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../../../.." && pwd)
(cd "$d" && sha256sum --quiet -c SHA256SUMS)
mkdir "$3"
cd "$3"
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$d/union.cpp" -o union
mkdir s16 s17
zstd -qdc "$d/small.zst" |awk 'NF!=2||$1!~/^s1[67]\/[a-h][1-8][a-h][1-8]\.dag$/{exit 1} {print $2 > $1}'
zstd -qdc "$d/plans.zst" >all.plans
read -r root first <"$d/roots"
s16=$root$first
s17=${s16}c1b2c3b2
while read -r dir move slots profile scale; do
    x=$dir-$move
    case "$dir" in
        s16) key=$s16$move ;;
        s17) key=$s17$move ;;
        *) exit 2 ;;
    esac
    if [[ ${SEARCH:-0} == 1 ]];then
        "$p/pilot" "$key" 4 "$slots" "$profile" "$scale" >"$x.plan"
    else
        grep "^$key" all.plans >"$x.plan"
    fi
    "$p/finish" "$key" "$x.plan" 70000000 "$x"
    ln "$x/1.dag" "$dir/$move.dag"
done <"$d/pilots.tsv"
{ echo c3b2; ./union "$s17" s17; } >s16/c1b2.dag
./union "$s16" s16 >suffix
cmp suffix <(zstd -qdc "$d/strategy.zst")
bash "$d/replay.sh" "$w" proof
