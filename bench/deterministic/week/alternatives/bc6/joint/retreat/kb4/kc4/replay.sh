#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
k=$(cat "$d/../key")f1a6b7a6b4c4
moves(){
    printf '%s\n' "$1" | "$w/check" --positions | "$w/expand" | cut -f1 | sort
}
test "$(moves "${k}d6d5")" = "${k}d6d5c4d5"
test "$(moves "${k}d6d5c4d5f8d6")" = "${k}d6d5c4d5f8d6d5d6"
p=${k}d6d5c4d5f8d6d5d6d7d6
test "$(moves "${k}d6d5c4d5f8d6d5d6")" = "$p"
moves "$p" >legal
cut -f1 "$d/request.tsv" |tail -n+2 |sort |cmp - legal
mkdir cuts
zstd -qdc "$d/strategy.zst" >cuts/1.dag
head -3 cuts/1.dag |cmp - <(printf '%s\n' d6d5 f8d6 d7d6)
printf '%s\t1\n' "$k" >cuts/manifest
for v in verify-dag verify-dag-bits;do
    "$w/$v" cuts <cuts/manifest >"$v.tsv"
    cmp "$v.tsv" "$d/checked.tsv"
    cut -f1,2 "$v.tsv" |cmp - cuts/manifest
done
echo 'Black wins after 21.Kc4 by 21...d5.'
