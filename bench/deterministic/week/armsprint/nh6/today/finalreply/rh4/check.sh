#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
k=$(cat "$d/key")
[[ $k == xc2c4b7b5c4b5d7d6a2a4b8c6b5c6g8h6g2g4h6g4d1c2g4f2c2h7h8h7e1f2h7h2h1h2c8d7c6d7e8d7a1a3d7c6a3e3d8b8e3e7b8b2e7f7b2d2f7c7c6c7b1d2g7g5h2h4g5h4 ]]
echo "${k%????}" |"$w/check" --positions|"$w/expand" |cut -f1|cmp - "$d/key"
echo "$k"|"$w/check" --positions|"$w/expand"|tee choices |"$w/expand"|cut -f1|sort -u >all
test "$(wc -l <choices)" = 19
cut -d, -f1 "$d/raw.csv"|sort |cmp - all
zstd -dc "$d/small.zst" >trees
"$w/check" <trees >signed
"$w/bits" <trees |cmp - signed
cmp signed "$d/signed"
cut -f1 signed|sort -u >found
comm -23 found all >outside
test ! -s outside
awk -v k="$k" '$2==-1 {print substr($1,length(k)+1,4)}' signed|sort -u >lost
test "$(wc -l <lost)" = 10
cat lost
