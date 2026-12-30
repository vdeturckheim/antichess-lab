#!/usr/bin/env bash
# Verify exact histories twice, then account for all options on White's 17th.
set -euo pipefail
export LC_ALL=C
(($#==2)) || { echo "usage: replay.sh BIN NEW_DIR" >&2; exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd -- "$2"
root=xc2c4b8c6d1b3c6b4b3b4d7d5c4d5d8d5b4b7d5g2b7a8g2h2a8c8h2f2e1f2g7g5h1h7h8h7c8e8h7h2e8e7h2f2e7c7f2f1c7a7f1c1a7f7c1b1f7g8b1a1g8f8a1g1
echo "$root" | "$w/check" --positions | "$w/expand" | cut -f1 |sort >legal
"$w/check" <"$p/short.tsv" >short.sign
"$w/bits" <"$p/short.tsv" |cmp - short.sign
awk '$2!=1 || $3<1{exit 1}{n+=$3}END{if(NR!=17||n!=146)exit 1}' short.sign
cut -f1 short.sign >solved
printf '%s\t1\n' "${root}d2d4" >manifest
zstd -qdc "$p/d4.zst" >1.dag
"$w/verify-dag" . <manifest >sign
"$w/verify-dag-bits" . <manifest |cmp - sign
cmp "$p/d4.sign" sign
awk -v k="${root}d2d4" '$1!=k||$2!=1||$3!=4769740||$4!=95213{exit 1} END{if(NR!=1)exit 1}' sign
cut -f1 sign >>solved
[[ $(head -1 1.dag) = g5g4 ]]
echo "${root}d2d4g5g4" | "$w/check" --positions | "$w/expand" |cut -f1 >responses
[[ $(wc -l <responses) -eq 28 ]]
while read -r move budget;do
    printf '%s\t1\n' "${root}${move}g5g4" >manifest
    zstd -qdc "$p/$move.zst" >1.dag
    "$w/verify-dag" . <manifest >sign
    "$w/verify-dag-bits" . <manifest |cmp - sign
    cmp "$p/$move.sign" sign
    awk -v k="${root}${move}g5g4" '$1!=k||$2!=-1||$3<1{exit 1} END{if(NR!=1)exit 1}' sign
    echo "${root}${move}" >>solved
done <"$p/other.tsv"
sort solved >checked
comm -23 legal checked >open
cat open checked |sort |cmp - legal
[[ $(wc -l <legal) -eq 29 && $(wc -l <open) -eq 7 ]]
echo "Black wins after $(wc -l <checked) of White's 29 moves. The other $(wc -l <open) remain unclassified."
