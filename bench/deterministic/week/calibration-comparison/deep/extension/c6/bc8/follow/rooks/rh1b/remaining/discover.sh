#!/usr/bin/env bash
# Optional search. Local table coverage and the pilot build can affect proposals.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 && -n ${WDL:-} ]] || { echo 'usage: WDL=... discover.sh PILOT_BIN NEW_DIR' >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$1")
mkdir "$2";cd "$2"
export PILOT_SIDE=black PILOT_SIGN=-1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_DEFER_MISSING=1 PILOT_MERGE=first PILOT_RESET_DEPTH=12
unset PILOT_RESUME_MOVES PILOT_RESUME_PREFIX
i=0
while read -r key _;do
    i=$((i+1))
    mkdir "$i"
    (
        cd "$i"
        out=first
        if [[ $i == 2 ]];then
            bash "$here/graft.sh" "$p" "$key"
        else
            cap=130000000
            steps=6700000
            "$p/pilot" "$key" 4 "$cap" 14 0 >plan 2>pilot.log
            if ! "$p/finish-small" "$key" plan "$steps" first >stats 2>log;then
                test -s first/prefix
                PILOT_RESUME_PREFIX="$PWD/first/prefix" "$p/finish-small" "$key" plan 20800000 more >stats2 2>log2
                out=more
            fi
        fi
        for b in verify verifybits;do
            printf '%s\t1\n' "$key" |"$p/black/$b" "$out" >"$b.tsv"
        done
        cmp verify.tsv verifybits.tsv
        sed -n "${i}p" "$here/verified.tsv" |cmp - verify.tsv
        zstd -dc "$here/$i.zst" |cmp - "$out/1.dag"
    )
done <"$here/verified.tsv"
[[ $i == 3 ]]
