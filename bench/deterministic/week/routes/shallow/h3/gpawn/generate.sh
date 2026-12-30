#!/usr/bin/env bash
# Optional search experiment. The proof-only replay needs no table files.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
id=$1 p=$(realpath "$2") w=$(realpath "$3") v=$(realpath "$4")
mkdir -- "$5"
cd "$5"
: "${WDL:?Set WDL to a colon-separated list of local table directories}"
case "$id" in kc5|rg8|g6|kf2|na3) ;; *) exit 2;; esac
read -r tag engine side sign cutoff slots profile scale < <(awk -v n="$id" '$1==n' "$d/parameters.tsv")
key=$(awk -v n="$id" '$1==n {print $2}' "$d/checked.tsv")
export PILOT_SIDE=$side PILOT_SIGN=$sign PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_DEFER_MISSING=1 PILOT_PATH_LIMIT=511
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_GRAFT PILOT_REPLAN
if [[ ${FRESH:-0} == 1 ]];then
    "$p/$engine" "$key" "$cutoff" "$slots" "$profile" "$scale" >seed 2>seed.log
else
    zstd -dc "$d/dag/$id.seed.zst" >seed
fi
mail="$w/verify-dag"
bits="$w/verify-dag-bits"
if [[ $side == white ]];then mail="$v/verify";bits="$v/verifybits";fi
printf '%s\t1\n' "$key" >manifest
finish=${FINISH:-$p/finish-small}
for depth in 50 91;do
    export PILOT_RESET_DEPTH=$depth
    cap=123000000
    if [[ $depth == 91 ]];then
        cap=43000000
        export PILOT_RESUME_MOVES=$PWD/50/unfinished
    fi
    if "$finish" "$key" seed "$cap" "$depth" >"$depth.stats" 2>"$depth.log";then
        "$mail" "$depth" <manifest >proof
        "$bits" "$depth" <manifest |cmp - proof
        awk -v k="$key" -v s="$sign" 'NF!=6 || $1!=k || $2!=s {exit 1}END{if(NR!=1)exit 1}' proof
        cat proof
        exit 0
    else
        status=$?
        [[ $status == 3 && $depth == 50 && -s 50/unfinished ]] ||exit "$status"
    fi
done
exit 1
