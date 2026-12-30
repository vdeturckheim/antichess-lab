#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_TOOLS NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../../../..")
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
for name in cover test;do
    g++ -std=c++23 -I"$repo" -O3 -march=native "$d/$name.cpp" -o "$name"
done
./test
zstd -qdc "$d/trees.zst" >trees
"$w/check" <trees >signed
"$w/bits" <trees |cmp - signed
[[ $(wc -l <signed) == 1733 ]]
./cover "$d/candidates" signed policy >summary
cmp summary "$d/summary"
for p in independent joint;do
    cut -f2 "policy/$p.open" |sort >"$p.keys"
    "$w/check" --positions <"$p.keys" |awk -F'\t' 'BEGIN{OFS="\t"} {print $1,$2,1,1,substr($1,1,length($1)-4)}' >"$p.list"
done
zstd -qdc "$d/samples.zst" >samples
zstd -qdc "$d/found.zst" >found
function close_selected {
    local p=$1
    # Compose first at White's turn, then one level higher at Black's.
    # A verified win there requires a complete strategy at the chosen move.
    awk '{print $1; print substr($1,1,length($1)-4)}' "policy/$p.moves" >parents
    "$w/combine" parents merged >closed
    sed 's/c8h3h1h3a7a2a1a2/a7a2a1a2c8h3h1h3/' closed >other
    cat closed other >both
    if [[ ! -s both ]];then : >outcomes;return;fi
    "$w/check" <both >outcomes
    "$w/bits" <both |cmp - outcomes
}
cp trees merged
for p in independent joint;do
    close_selected "$p"
    [[ ! -s outcomes ]]
done
while read -r name round budget positions histories expanded verified rest;do
    if [[ $name == run ]];then continue;fi
    case $name in
        independent*|si*) p=independent;;
        joint*|sj*) p=joint;;
        *) exit 1;;
    esac
    awk -F'\t' -v n="$name" '$1==n' samples |cut -f2- >trace
    [[ $(wc -l <trace) == "$histories" ]]
    cut -f1 trace |sort |cmp - "$p.keys"
    awk -F'\t' -v n="$name" '$1==n' found |cut -f2- >results
    "$w/check" <results >out
    "$w/bits" <results |cmp - out
    [[ $(wc -l <out) == "$verified" ]]
    awk '$5!=0{print $1"\t"$5}' trace |sort >expected
    cut -f1,2 out |sort |cmp - expected
    if [[ $name == s* ]];then
        [[ $(wc -l <"policy/$p.work") == "$positions" ]]
    else
        [[ $(cut -f2 "$p.list" |sort -u |wc -l) == "$positions" ]]
    fi
    cat trees results >merged
    close_selected "$p"
    cmp outcomes "$d/closed.tsv"
done <"$d/batches.tsv"
# Repeat the independent verification for the timed trials. The
# single-gap queues include only moves with one uncovered reply.
zstd -qdc "$d/race-trees.zst" >race_trees
zstd -qdc "$d/race-samples.zst" >race_samples
while read -r name positions histories expanded verified parents rest;do
    if [[ $name == trial ]];then continue;fi
    case $name in
        i*) p=independent;;
        j*) p=joint;;
        *) exit 1;;
    esac
    case $name in
        *one*) awk -F'\t' 'NR==FNR{n[$5]++;next} n[$5]==1' "$p.list" "$p.list" >queue;;
        *) cp "$p.list" queue;;
    esac
    awk -F'\t' -v n="$name" '$1==n' race_samples |cut -f2- >trace
    [[ $(wc -l <trace) == "$histories" && "$parents" == 1 ]]
    cut -f1 trace |sort |cmp - <(cut -f1 queue |sort)
    awk -F'\t' -v n="$name" '$1==n' race_trees |cut -f2- >results
    "$w/check" <results >out
    "$w/bits" <results |cmp - out
    [[ $(wc -l <out) == "$verified" ]]
    awk '$5!=0{print $1"\t"$5}' trace |sort |cmp - <(cut -f1,2 out |sort)
    cut -f5 queue |sort -u >policy/trial.moves
    cat trees results >merged
    close_selected trial
    cmp outcomes "$d/closed.tsv"
done <"$d/timing.tsv"
cat summary
