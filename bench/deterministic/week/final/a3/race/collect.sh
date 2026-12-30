#!/usr/bin/env bash
# Recheck full proofs and export observations, never private library files.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 && $2 =~ ^[0-3]$ ]] || { echo "usage: collect.sh WEEK_TOOLS RANK RUN_DIRECTORY NEW_DIR" >&2;exit 2; }
w=$(realpath "$1")
r=$2
mkdir "$4"
out=$(realpath "$4")
cd "$3"
key=xc2c4b7b5c4b5d7d6a2a3
case "$r" in
    0) tags=(counter128 cpu cpu16 cpu64);;
    1) tags=(cpu bands128 cpu64 cpu16);;
    2) tags=(negamax128 cpu cpu16 cpu64);;
    3) tags=(cpu material128 cpu64 cpu16);;
esac
tags+=(delay)
for tag in "${tags[@]}";do
    read -r seconds user rss rc <"$tag.time"
    [[ $rc == 0 ]]
    cmp "$tag/first/gaps" cpu/first/gaps
    cmp "$tag/first.trace" cpu/first.trace
    "$w/check" <"$tag/done/win.tsv"|cmp - "$tag/signed"
    "$w/bits" <"$tag/done/win.tsv"|cmp - "$tag/signed"
    sha256sum "$tag/done/win.tsv"|cut -d' ' -f1|cmp - "$tag/digest"
    read -r root sign size <"$tag/signed"
    [[ $root == "$key" && $sign == 1 && $(wc -l <"$tag/signed") == 1 ]]
    steps=$(wc -l <"$tag/trace")
    main=$(awk '{n+=$6}END{printf "%.0f",n}' "$tag/trace")
    awk -v t="$tag" '{print t"\t"$0}' "$tag/trace" >>"$out/traces.tsv"
    batch=0
    hits=0
    if [[ -d $tag/batch ]];then
        d=$tag/batch
        "$w/check" <"$d/proofs.tsv"|cmp - "$d/signs.tsv"
        "$w/bits" <"$d/proofs.tsv"|cmp - "$d/signs.tsv"
        hits=$(wc -l <"$d/signs.tsv")
        awk -v t="$tag" '{print t"\t"$0}' "$d/signs.tsv" >>"$out/signs.tsv"
        if [[ $tag == cpu* ]];then
            batch=$(awk -F, '{n+=$2}END{if(NR!=10)exit 1;printf "%.0f",n}' "$d/search.csv")
            awk -v t="$tag" '{print t","$0}' "$d/search.csv" >>"$out/batches.csv"
        else
            cp "$d/rounds.tsv" "$d/scores.tsv" "$out/"
            batch=$(awk 'NR>1{n+=$5}END{printf "%.0f",n}' "$d/rounds.tsv")
        fi
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$r" "$tag" "$seconds" "$user" "$rss" "$rc" "$steps" "$main" "$batch" "$hits" "$size" "$(cat "$tag/digest")" >>"$out/results.tsv"
done
cut -f1-11 "$out/results.tsv"
