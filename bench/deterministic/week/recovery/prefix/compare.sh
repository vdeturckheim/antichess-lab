#!/usr/bin/env bash
# Paired runs on the exact same table inventory, with separate replays.
set -euo pipefail
export LC_ALL=C WDL_PIECES=6
unset D5_NO_SHARE BISHOP_FILTER DISCOUNT WITNESS_LOG WITNESS_POOL
: "${WDL:?set WDL}"
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
emit=$(realpath "$2")
mkdir "$3"
cd "$3"
printf 'test\tprefix\tcap\tprofile\tscale\tslots\treused\tresult\tdistinct\tchoices\tplies\tsearch_ms\ttotal_ms\n' >pairs.tsv
run(){
    local i=$1 enabled=$2 k=$3 cap=$4 profile=$5 scale=$6
    local f=$i-$enabled start search rc=0 verdict=unknown n=0 m=0 depth=0 slots reused
    mkdir "$f"
    if ((enabled));then unset PREFIX_ABLATION;else export PREFIX_ABLATION=1;fi
    printf '%s\t1\n' "$k" >"$f/root"
    start=$(date +%s%N)
    "$emit" "$k" "$cap" "$profile" "$scale" >"$f/1.dag" 2>"$f/log" || rc=$?
    search=$((($(date +%s%N)-start)/1000000))
    read -r _ slots reused _ <"$f/log"
    [[ $slots =~ ^[0-9]+$ && $reused =~ ^[0-9]+$ ]]
    if ((rc==0));then
        if "$w/verify-dag" "$f" <"$f/root" >"$f/sign" 2>"$f/array.err" &&
           "$w/verify-dag-bits" "$f" <"$f/root" >"$f/second" 2>"$f/bits.err" &&
           cmp -s "$f/sign" "$f/second";then
            read -r _ _ _ n m depth <"$f/sign"
            verdict=verified
        else
            verdict=rejected
        fi
    elif ((rc!=2));then
        exit "$rc"
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$i" "$enabled" "$cap" "$profile" "$scale" "$slots" "$reused" "$verdict" \
        "$n" "$m" "$depth" "$search" "$((($(date +%s%N)-start)/1000000))" |tee -a pairs.tsv
}
i=0
while read -r k _ cap profile scale;do
    ((++i))
    a=$((i%2))
    run "$i" "$a" "$k" "$cap" "$profile" "$scale"
    run "$i" "$((1-a))" "$k" "$cap" "$profile" "$scale"
done < <(paste "$p/../strike/kd1/cuts"/{manifest,search})
[[ $i == 3 ]]
