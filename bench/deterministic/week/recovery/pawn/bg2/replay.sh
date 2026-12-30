#!/usr/bin/env bash
# Replay the checked White replies available in this snapshot.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
out=$(realpath -m "$2")
mkdir "$out"
cd "$out"
k=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8d5g2f1g2
echo "$k" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
[[ $(wc -l <legal) == 20 && $(sort -u legal|wc -l) == 20 ]]
gzip -dc "$p/trees.tsv.gz" >trees
"$w/check" <trees >sign
"$w/bits" <trees |cmp - sign
cmp sign "$p/trees.sign"
awk -v k="$k" 'index($1,k)!=1||length($1)!=length(k)+4||$2!=1||seen[$1]++{exit 1}
{n+=$3; print $1} END{if(NR!=15||n!=206244)exit 1}' sign |sort >checked
comm -13 legal checked >extra
[[ ! -s extra ]]
comm -23 legal checked >open
[[ $(wc -l <open) == 5 ]]
cmp open "$p/open.keys"
printf '15 of 20 Black replies have checked White wins in trees.tsv.gz. Remaining in this file\n'
sed "s/^$k//" open
