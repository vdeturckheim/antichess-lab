#!/usr/bin/env bash
# Run "bounded" and "dfpn" in separate fresh directories.
set -euo pipefail
export LC_ALL=C OMP_NUM_THREADS=1
d=$(cd "$(dirname "$0")" && pwd)
repo=${4:-$(realpath "$d/../../../../..")}
b=$(realpath "$1")
mkdir "$2"
cd "$2"
case "$3" in
bounded)
    for src in sweep defend; do
        "${CXX:-g++}" -std=c++23 -O3 -march=native -I"$repo" "$d/$src.cpp" -o "$src"
    done
    # Preserve the exact search order because the caches are shared.
    v=xc2c4b8c6b2b4c6b4
    printf '%s\n' "${v}d1b3b4a2b3b7a2c1" "${v}d1a4b4a2a4d7a2c1" "${v}d1a4b4a2a4a7a2c1" >four
    awk 'length($1)>40{print $1}' "$d/sweep.tsv" >seven
    for group in four seven; do
        ./sweep 0 4000000 <"$group" >>raw 2>>log
        ./defend 0 10000000 <"$group" >>defense
    done
    sort log |cmp - "$d/sweep.tsv"
    sort defense |cmp - "$d/defense.tsv"
    sort raw |cmp - <(gzip -dc "$d/sweep.tsv.gz")
    grep 'f2f3b2b1$' seven >exception
    ./sweep 3 33500000 <exception >none 2>bound
    [[ ! -s none ]]
    ./defend 3 36500000 <exception >>bound
    cmp bound "$d/bound.tsv"
    ;;
dfpn)
    cut -f1,2 "$d/trials.tsv" |sort -u >runs
    while read -r name cap; do
        awk -v r="$name" '$1==r{print $3}' "$d/trials.tsv" >keys
        "$b/survey" scratch.db "$cap" 16 4 0 <keys >>proofs 2>result
        awk -v k="$name" '{print k"\t"$0}' result >>log
    done <runs
    awk '{print $1,$3,$4,$7}' "$d/trials.tsv" |sort >expected
    awk '{print $1,$2,$3,$6}' log |sort |cmp - expected
    sort proofs |cmp - <(gzip -dc "$d/dfpn.tsv.gz")
    ;;
*) exit 2 ;;
esac
echo "Regenerated $3 results."
