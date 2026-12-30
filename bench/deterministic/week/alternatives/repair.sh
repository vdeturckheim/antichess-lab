#!/usr/bin/env bash
# Spend bounded effort on at most two distinct White second moves each.
set -euo pipefail
export LC_ALL=C REPAIR_EXPORT=1
w=$(realpath "$1")
base=$(realpath -m "$2")
rank=$3
[[ $rank =~ ^[0-3]$ ]]
keys=(a2a3 d1b3 d1a4 d1c2 g2g4 c4c5 b2b4 d2d4)
target(){
    local key=xc2c4b8c6$1 wave=0 until=$2
    mkdir "$key"
    cd "$key"
    local db=$PWD/cache.db
    "$w/book" "$db" add </dev/null
    export wave
    unset PRIOR_GRAPH NOMINATIONS
    for cap in 9000000 18000000 36000000 60000000;do
        if (($(date +%s)>=until));then break;fi
        wave=$((wave+1))
        "$w/repair" "$db" "$key" black 22 "$cap" 16 "$until" "$wave" 2>"$wave.trace"
        cat "$wave/report"
        for f in "$wave/win.tsv" "$wave/internal.tsv";do
            if [[ -s $f ]];then
                "$w/check" <"$f" >"$f.signs"
                "$w/bits" <"$f" |cmp - "$f.signs"
            fi
        done
        if [[ -s $wave/win.tsv ]];then break;fi
        export PRIOR_GRAPH=$PWD/$wave/graph
    done
}
mkdir "$base";cd "$base"
stop=$(( $(date +%s)+${SECONDS_PER_ROOT:-480} ))
target "${keys[rank]}" "$stop" &
pid=$!
target "${keys[rank+4]}" "$stop" &
other=$!
rc=0
wait "$other" || rc=1
wait "$pid" || rc=1
exit "$rc"
