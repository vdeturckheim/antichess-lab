#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3";cd "$3";mkdir wins counter
r=xc2c4b7b5c4b5d7d6g2g4c8g4d1c2g4e2e1e2a7a6b5a6a8a6c2c7d8c7b2b4a6a2a1a2c7c1g1f3c1f1h1f1b8a6a2a6e8d7a6d6d7d6f3e5d6e5d2d4e5d4b1c3d4c3f1b1c3b4b1b4
zstd -qdc "$d/wins.tar.zst" >wins.tar
for i in {1..16};do tar -xOf wins.tar "$i.dag" >"wins/$i.dag";done
zstd -qdc "$d/counter.zst" >counter/1.dag
awk 'NF!=6||$2!=1||seen[$1]++{exit 1}{print $1"\t1"}END{if(NR!=16)exit 1}' "$d/wins.tsv" >wins/manifest
printf '%s\t1\n' "${r}f7f5b4g4f5g4e2f3g4f3" >counter/manifest
for v in verify verifybits;do
    "$white/$v" wins <wins/manifest |cmp - "$d/wins.tsv"
done
for v in verify-dag verify-dag-bits;do
    "$w/$v" counter <counter/manifest |cmp - "$d/counter.tsv"
done
printf '%s\t-1\n' "${r}f7f5b4g4f5g4e2f3g4f3" |cmp - <(cut -f1,2 "$d/counter.tsv")
for k in "$r" "${r}h7h6b4d4";do
    echo "$k" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
    if [[ $k == "$r" ]];then
        test "$(wc -l <legal)" = 10
        printf '%s\n' "${r}f7f5" "${r}h7h6" >left
    else
        test "$(wc -l <legal)" = 9
        echo "${k}f7f5" >left
    fi
    comm -23 legal left >>expected
done
sort expected |cmp - <(cut -f1 wins/manifest|sort)
touch VERIFIED
