#!/usr/bin/env bash
# Repeat the exact stored search budgets, without downloading tables.
set -euo pipefail
[[ $# == 4 ]] || { echo 'usage: discover.sh PILOT_SOURCE PILOT_BIN D5_SPLIT NEW_DIR' >&2;exit 2; }
export LC_ALL=C PILOT_MERGE=first PILOT_DEFER_MISSING=1 PILOT_SIDE=black WDL_PIECES=6 PILOT_PRUNE=5
: "${WDL:?absolute path to local table directories}"
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "$1");bin=$(realpath "$2");split=$(realpath "$3")
mkdir "$4";cd "$4"
base=$(sed -n '2p' "$here/../../rh4/rooks")h8g8h4g4g8g4c3c2h7g5
e=${base}c1a1g4e4a1e1e4e1
f=${base}c1a1g4f4a1f1f4f1
k=${base}c1a1g4f4
unset D5_NO_SHARE
for m in '' c2c1 c2d1;do
    limit=36300000
    [[ -n "$m" ]] || limit=2940000
    WDL_PIECES=0 "$split" "$k$m" black "$limit" 14 4 1 "$m.gaps" 2>"$m.log"
done >rf4
zstd -dc "$here/rf4.zst" |cmp - rf4
complete(){
    PILOT_SIGN=$3 bash "$src/complete.sh" "$bin" "$2" "$1.plan" 5200000 "$1" 0
    cmp "$1/verified/verify.sign" "$here/$1.sign"
    zstd -dc "$here/$1.zst" |cmp - "$1/verified/1.dag"
}
while read -r name rook m cap rest;do
    [[ $name != name ]] || continue
    k=${!rook}$m
    PILOT_SIGN=1 "$bin/pilot" "$k" 3 "$cap" 13 4 >"$name.plan" 2>"$name.log"
    complete "$name" "$k" 1
done <"$here/leaf.tsv"
while read -r name m cap rest;do
    [[ $name != name ]] || continue
    k=$e$m
    PILOT_SIGN=-1 "$bin/pilot" "$k" 3 "$cap" 14 0 >"$name.plan" 2>"$name.log"
    complete "$name" "$k" -1
done <"$here/extra.tsv"
old=${base}a2a3g5e6c1a1g4f4a1f1f4f1
new=${f}a2a3g5e6
zstd -dc "$here/../rf4/plan.zst" |awk -v a="$old" -v b="$new" 'index($0,a)==1{print b substr($0,length(a)+1)}' >transferred.plan
PILOT_PRUNE=6 complete transferred "$new" -1
