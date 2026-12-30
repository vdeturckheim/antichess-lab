#!/usr/bin/env bash
# Test the unresolved bishop promotions and both pawn-move orders.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir -- "$3"
cd "$3"
base=$(head -1 "$d/../residual" |cut -c1-109)e8d7c6d7
zstd -dcq "$d/white17.zst" >trees
"$w/check" <trees >signs
"$w/bits" <trees |cmp - signs
cmp signs "$d/white17.sign"
awk '$2!=1 || seen[$1]++{exit 1} END{if(NR!=23)exit 1}' signs
mkdir streams
n=0
for suffix in d6d5d7c8be7e6 e7e6d7c8bd6d5 d6d5d7c8bh6h5 e7e5d7c8bf8g7;do
    ((++n))
    printf '%s\t1\n' "$base$suffix" >>manifest
    if ((n==2));then ln streams/{1,2}.dag
    else zstd -dcq "$d/$suffix.zst" >"streams/$n.dag";fi
done
head -2 manifest |cut -f1 |"$w/check" --positions |cut -f2 >boards
[[ $(sort -u boards|wc -l) == 1 ]]
"$white/verify" streams <manifest >verified
"$white/verifybits" streams <manifest |cmp - verified
cmp verified "$d/verified17"
for suffix in d6d5d7c8b e7e6d7c8b e7e5d7c8b;do
    k=$base$suffix
    echo "$k" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
    awk -v k="$k" 'index($1,k)==1 && $2==1 {print $1}' signs verified |sort -u >covered
    comm -23 legal covered >todo
    comm -13 legal covered |cmp - /dev/null
    printf '%s\t%s\t%s\n' "$suffix" "$(wc -l <covered)" "$(wc -l <legal)"
    cat todo >>pending
done
cmp pending "$d/open17"
