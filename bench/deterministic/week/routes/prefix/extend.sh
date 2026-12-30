#!/usr/bin/env bash
# Extend only the one pending six-ply path on the 21.1M 5923 retry.
set -euo pipefail
[[ $# == 4 ]] || { echo 'usage: extend.sh TOOLS BIN BLOCKED_RUN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
bin=$(realpath "$2")
run=$(realpath "$3")
mkdir "$4"
cd "$4"
r=$(awk '$1==5923{print $4}' "$d/blocked.keys")
p=$run/raw/5923/guarded
[[ $(wc -l <"$p.open") == 1 ]]
gap=$(cat "$p.open")
[[ $gap == "${r}g7f6b2b4d8c8e2e4c8c1d1h5" ]]
bash "$d/retry.sh" "$w" "$bin" "$gap" 42200000 child
cat "$p.tsv" child/result/1/control.tsv >pieces
# There are six non-promotion moves from the root to this gap.
for n in 0 4 8 12 16 20;do echo "${gap:0:${#r}+n}"; done >parents
"$w/combine" parents pieces >composed
head -1 composed >new.tsv
[[ $(cut -f1 new.tsv) == "$r" ]]
cat "$run/raw/1592/guarded.tsv" new.tsv >wins.tsv
zstd -qdc "$d/wins.tsv.zst" | cmp - wins.tsv
for exe in check bits; do "$w/$exe" <wins.tsv | cmp - "$d/wins.sign"; done
