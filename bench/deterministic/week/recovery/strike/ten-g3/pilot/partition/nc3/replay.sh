#!/usr/bin/env bash
# Regenerate the first cut, then two narrower cuts. Recheck the merged parents.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/..")
repo=$(realpath "$p/../../../../../../../..")
w=$(realpath "$1")
mkdir "$2";cd "$2"
"${CXX:-g++}" -O3 -I"$repo" -std=c++23 "$p/partition.cpp" -o partition
key=$(cut -f1 "$d/seed.tsv")
zstd -qdc "$d/knight.zst" >plan
./partition "$key" black 450 4 <plan >kjobs
cmp kjobs "$d/kjobs"
for trial in ksearch ksub1 ksub42;do
    for i in 0 1 2 3;do
        r=$trial/rank$i
        bash "$p/unpack.sh" "$d/$r/index" "$d/$r/archive.zst" "$r"
    done
done
for n in 1 42;do
    read -r rank child sign mass < <(sed -n "${n}p" kjobs)
    grep "^$child" plan |./partition "$child" black 38 4 >sub$n
    cmp sub$n "$d/sub$n"
    bash "$p/merge.sh" "$w" black "$child" "$sign" "sub$n" "ksub$n" "child$n" >>children.tsv
    r=ksearch/rank$rank
    if [[ -f "$r/$n.dag" ]];then
        # The fourth profile completed 42 independently. Check it as well.
        mkdir original
        cp "$r/$n.dag" original/1.dag
        printf '%s\t1\n' "$child" >original/manifest
        "$w/verify-dag" original <original/manifest >original/sign
        "$w/verify-dag-bits" original <original/manifest |cmp - original/sign
        awk -v n="$n" '$1==n' "$r/index" |cut -f2- |cmp - original/sign
    fi
    awk -v k="$n" '$1!=k' "$r/index" >tmp
    printf '%s\t%s\n' "$n" "$(cat "child$n/sign")" >>tmp
    mv tmp "$r/index"
    zstd -qc "child$n/parent/1.dag" >"$r/$n.zst"
done
cmp children.tsv "$d/children.tsv"
bash "$p/merge.sh" "$w" black "$key" 1 kjobs ksearch parent >result.tsv
cmp result.tsv "$d/result.tsv"
zstd -qdc "$d/win.zst" |cmp - parent/parent/1.dag
cat result.tsv
touch VERIFIED
