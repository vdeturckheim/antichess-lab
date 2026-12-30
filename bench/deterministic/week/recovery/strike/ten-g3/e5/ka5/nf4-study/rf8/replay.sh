#!/usr/bin/env bash
# Check the Rf8 stream and the partition of legal replies after 23.Kc5.
# The sibling trees are checked by the two adjacent replay scripts.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3";cd "$3"
moves(){
    echo "$1"|"$w/check" --positions|"$w/expand"|cut -f1|sort
}
n=$(cat "$d/../../root")g3g4a5b4c3b4h8d8g4g5e7g6e3e4d8d2c1d2g6f4
moves "$n"|cmp - <(echo "${n}d2f4")
moves "${n}d2f4"|cmp - <(echo "${n}d2f4e5f4")
k=${n}d2f4e5f4b4c5
moves "$k" >legal
[[ $(wc -l <legal) == 14 ]]
key=${k}c8f8
printf '%s\t1\n' "$key" >manifest
cut -f1 "$d/../manifest" "$d/../rooks/manifest" manifest|sort|cmp - legal
zstd -qdc "$d/strategy.zst" >1.dag
for tool in verify verifybits;do
    "$white/$tool" . <manifest |cmp - "$d/verify.tsv"
done
awk -v k="$key" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$d/verify.tsv"
cat "$d/verify.tsv"
