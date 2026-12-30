#!/usr/bin/env bash
# Repeat the controlled search jobs in a new directory on Linux.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
d=$p/data
e=$p/endings
mkdir "$2"
cd "$2"
unset WITNESS_POOL WDL_PIECES
export WITNESS_LOG=$PWD/plain.hits
measure(){
    local file=$1
    shift
    /usr/bin/time -f '%e %U %S %M' -o "$file.time" "$@"
}
compare(){
    local f=$1 dir=$2
    cmp "$f.hits" "$dir/$f.hits"
    cut -f1-5,7- "$f.log"|cmp - <(cut -f1-5,7- "$dir/$f.log")
    if [[ -f $dir/$f.zst ]];then
        zstd -dcq "$dir/$f.zst"|cmp - "$f.tsv"
        "$b/check" <"$f.tsv" >"$f.sign"
        "$b/bits" <"$f.tsv"|cmp - "$f.sign"
    else
        [[ ! -s $f.tsv ]]
    fi
    echo "$f $(cat "$f.time")"
}
zstd -dcq "$d/library.zst" |measure index "$b/pack" black 21 6000000 pool 2>build.log
cmp build.log "$d/build.log"
measure plain "$b/survey" plain.db 18000000 16 4 1 <"$d/unknown" >plain.tsv 2>plain.log
compare plain "$d"
export WITNESS_POOL=$PWD/pool WITNESS_LOG=$PWD/seeded.hits
measure seeded "$b/survey" seeded.db 18000000 16 4 1 <"$d/unknown" >seeded.tsv 2>seeded.log
compare seeded "$d"
if [[ -z ${WDL:-} ]];then echo "Set WDL to repeat table experiments";exit 0;fi
export WDL_PIECES=4 WITNESS_LOG=$PWD/middle.hits
measure middle "$b/survey-wdl" middle.db 18000000 16 4 1 <"$d/unknown" >middle.tsv 2>middle.log
compare middle "$e"
unset WITNESS_POOL
for f in cold guided;do
    export WITNESS_LOG=$PWD/$f.hits
    if [[ $f == cold ]];then WDL_PIECES=0;else WDL_PIECES=4;fi
    measure "$f" "$b/survey-wdl" "$f.db" 2000000 16 4 1 <"$e/endkeys" >"$f.tsv" 2>"$f.log"
    compare "$f" "$e"
done
for phase in first retry;do
    if [[ $phase == first ]];then budget=12000000;input=endkeys;m=result2
    else budget=48000000;input=later;m=result3;fi
    measure "$phase" "$b/reset" "$budget" "$phase" <"$e/$input" >"$m" 2>"$phase.log"
    cut -f1-6 "$m" |cmp - <(cut -f1-6 "$e/$m")
    for f in "$e/$phase"/*.dag.gz;do
        name=${f##*/}
        gzip -dc "$f"|cmp - "$phase/${name%.gz}"
    done
    "$b/verify-dag" "$phase" <"$m" >"$phase.sign"
    "$b/verify-dag-bits" "$phase" <"$m" |cmp - "$phase.sign"
    echo "$phase $(cat "$phase.time")"
done
