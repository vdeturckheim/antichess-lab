#!/usr/bin/env bash
# Rebuild each stream under the full occurrence of the game.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: bash replay.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath -e "$1")
v=$(realpath -e "$2")
mkdir -- "$3"
cd "$3"
zstd -qdc "$d/json.zst" >json
"$w/check" <json >mini
"$w/bits" <json |cmp - mini
cmp mini "$d/sign"
awk '$2!=1||seen[$1]++{exit 1}' mini
# The first two prefixes reach the same 20.Rd1 state. We replay each
# independently to check ordering, the 100-ply bound and repeated states.
mkdir dag
zstd -qdc "$d/rd1.zst" >common
cat "$d/g-prefix" common >dag/1.dag
cat "$d/b-prefix" common >dag/2.dag
ln common dag/3.dag
ln common dag/4.dag
ln dag/1.dag dag/5.dag
ln dag/2.dag dag/6.dag
awk '{print $1 "\t1"}' "$d/white.sign" >manifest
"$v/verify" dag <manifest >checked
"${WHITE_BITS:-$v/verifybits}" dag <manifest |cmp - checked
cmp checked "$d/white.sign"
awk 'NF!=6||$2!=(NR==3||NR==4?-1:1)||seen[$1]++{exit 1} END{if(NR!=6)exit 1}' checked

while read -r name key;do
    echo "$key" |"$w/check" --positions |"$w/expand" |cut -f1 |sort |
        awk -v t="$name" '{print t "\t" $1}'
done <"$d/parents" >cases
cmp cases "$d/cases"
awk 'NR==FNR{ok[$1]=1;next} !($2 in ok){print}' <(cat mini checked) cases >holes
cmp holes "$d/uncovered"
echo 'Both verifiers agreed on all stored histories. Uncovered replies follow.'
cat holes
