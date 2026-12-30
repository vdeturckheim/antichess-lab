#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: compare.sh PILOT_BIN NEW_DIRECTORY' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_MERGE=first PILOT_DEFER_MISSING=1
export WDL_PIECES=5 PILOT_PRUNE=5
: "${WDL:?Provide the paths to antichess tables}"
key=$(awk '$1==7{print $2}' "$here/pilots.tsv")
while read -r cut slots remaining;do
    [[ $cut != pieces ]] || continue
    tag=$cut-$slots
    status=0
    /usr/bin/time -f '%e\t%M' -o "$tag.time" "$bin/pilot" "$key" "$cut" "$slots" 14 4 \
        >"$tag.plan" 2>"$tag.log" || status=$?
    if [[ $cut == 3 ]];then
        [[ $status == 1 && ! -s "$tag.plan" ]]
    else
        [[ $status == 0 ]]
        zstd -dc "$here/7.plan.zst"|cmp - "$tag.plan"
    fi
    printf '%s\t%s\t%s\n' "$cut" "$slots" "$(head -n1 "$tag.log")" >>comparison
done <"$here/cutoff.tsv"
tail -n +2 "$here/cutoff.tsv"|cut -f1-9|cmp - comparison
