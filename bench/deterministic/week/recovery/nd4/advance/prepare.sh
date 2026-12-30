#!/usr/bin/env bash
# Four independent investigations. Check the common evidence at startup.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 && $3 =~ ^[0-3]$ ]]
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
dual(){
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1" |cmp - "$1.signs"
}
k=xc2c4b8c6d2d4c6d4d1d4g7g5
x=${k}d4a7a8a7c1g5a7a2
q=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5c6d4b5d7d4e2
zstd -dcq "$p"/{d4,nd4}.zst >trees
for i in 2 0;do zstd -dcq "$p/../data/$i/hybrid.zst" >>trees;done
dual trees
"$w/book" checked.db add <trees
"$w/book" checked.db check
# Verify the exact obligations of a selected 3...g5 strategy.
cat "$p"/{siblings,gaps} >paths
printf '%s\n' "${k}c1g5" "${k}d4d7c8d7" "${k}d4h8g8h6" >>paths
awk '{print $1,0}' paths >cut
PRIOR_GRAPH=$PWD/cut "$w/repair" checked.db "$k" black 0 1 16 1 screen
[[ ! -s screen/win.tsv ]]
{ cat "$p/gaps"; echo "${k}c1g5"; }|sort >expected
sort screen/gaps |cmp - expected
"$w/check" --positions <screen/gaps >positions
awk '$3!="b"{exit 1}{p=$2 FS $3 FS $4 FS $5; count[p]++}
  END{for(i in count)t[count[i]]++;if(NR!=13 || t[2]!=6 || t[1]!=1)exit 1}' positions
echo "$q" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
"$w/book" checked.db probe <legal >covered
dual covered
awk '$2!=1{exit 1} END{if(NR!=2)exit 1}' covered.signs
comm -23 legal <(cut -f1 covered |sort) >unknown
[[ $(wc -l <unknown) == 6 ]]
case $3 in
    0) root=${x}a1a2b7b5c4b5;;
    1) root=$q;;
    2) root=${k}c1g5;;
    3) root=${x}a1a2b7b5g5e7f8e7c4b5;;
esac
echo "$root" >assigned
cut -c10- assigned >tracks
mkdir "$root"
zstd -qdc "$p/nd4-gaps.zst" >more
awk -v r="$root" 'BEGIN{print r,0}index($1,r)==1{print $1,0}' trees.signs more "$p/gaps" >"$root/black.plan"
PRIOR_GRAPH=$PWD/$root/black.plan "$w/repair" checked.db "$root" black 0 1 16 1 "$root/initial"
cat screen/report "$root/initial/report"
touch PREPARED
