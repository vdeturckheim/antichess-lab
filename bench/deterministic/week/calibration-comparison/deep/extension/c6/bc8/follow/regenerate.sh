#!/usr/bin/env bash
# Regenerate the search contributions before independent verification.
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: regenerate.sh PILOT_BIN NEW_DIRECTORY' >&2;exit 2; }
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1 PILOT_MERGE=first PILOT_DEFER_MISSING=1 WDL_PIECES=5 PILOT_PRUNE=5
: "${WDL:?Provide local antichess table directories}"
here=$(cd "$(dirname "$0")"&&pwd)
p=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$here/build.sh" "$p" lower
mkdir ng8 bh6 gr prior
root=$(head -1 "$here/manifest" | cut -f1)
seed=${root}h4h5e6e5
target=$(tail -1 "$here/manifest" | cut -f1)
PILOT_PRUNE=6 "$p/pilot" "$seed" 5 26500000 14 4 >plan
zstd -dc "$here/seed.zst"|cmp - plan
sort -u plan >ng8.hints
cp "$here/bh6.hints" .
n=0
while read -r casekey key cut slots steps cap rest;do
    [[ $casekey != case ]]||continue
    ((++n))
    mkdir "$n"
    "$p/pilot" "$key" "$cut" "$slots" 14 4 >"$n/raw" 2>"$n/log"
    if ((cap));then
        ./lower "$cut" 3 "$cap" <"$n/raw" >"$n/plan" 2>"$n/lower.log"
    else
        cp "$n/raw" "$n/plan"
    fi
    "$p/finish" "$key" "$n/plan" "$steps" "$n/tree" >"$n/proposal"
    printf '%s\t1\n' "$key" >"$n/manifest"
    for v in verify verifybits;do
        "$p/white/$v" "$n/tree" <"$n/manifest" >"$n/$v"
    done
    cmp "$n/verify" "$n/verifybits"
    awk '$2!=1{exit 1}END{if(NR!=1)exit 1}' "$n/verify"
    cat "$n/manifest" >>"$casekey.list"
    cp "$n/tree/1.dag" "$casekey/$(wc -l <"$casekey.list").dag"
done <"$here/search.tsv"
assemble(){
    local name=$1 key=$2
    zstd -dc "$here/$name.compact.zst" >"$name.trees"
    "$p/white/join" "$key" "$name.hints" "$name.trees" "$name.join" "$name.list" "$name"
}
assemble ng8 "$seed"
assemble bh6 "$target"
printf '%s\t1\n' "$seed" >seed.list
# Reuse wins already checked at the preceding level.
for i in 5 6;do
    zstd -dc "$here/../$i.zst" >"prior/$((i-4)).dag"
    sed -n "${i}p" "$here/../manifest" >>prior.list
done
zstd -dc "$here/../wins.zst"|awk -v k="${root}h4h5" 'index($1,k)==1&&length($1)==length(k)+4' >prior.trees
: >empty
"$p/white/join" "$root" empty prior.trees full seed.list ng8.join prior.list prior
cp full/1.dag gr/1.dag
cp bh6.join/1.dag gr/2.dag
for v in verify verifybits;do
    "$p/white/$v" gr <"$here/manifest" |cmp - "$here/results.tsv"
done
for i in 1 2;do zstd -dc "$here/$i.zst"|cmp - "gr/$i.dag";done
