#!/usr/bin/env bash
# The 14.Nf3 alternative to 14.Bg2. Reconstruct the active decision
# and the six deeper investigations independently of the search hardware.
set -euo pipefail
export LC_ALL=C
unset PRIOR_GRAPH NOMINATIONS REPAIR_EXPORT
[[ $# == 3 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
runs=$(realpath "$2")
mkdir "$3";cd "$3"
k=$(grep 'a1b1b8b1d2b1d8h4g1f3$' "$runs/1/keys")
echo "$k" >root
grep "^${k}h4h2h1h2" "$runs/1/batch/leaves2" >rook
zstd -qdc "$d/0/first.zst" >first
cat first rook >base
zstd -qdc "$d"/{0,1,2,3}/trees.zst >deep
zstd -qdc "$d"/{0,1,2,3}/pending.zst >gaps
cat base deep >trees
"$w/check" <trees >signs
"$w/bits" <trees|cmp - signs
[[ $(wc -l <base) == 22 && $(wc -l <deep) == 427 ]]
"$w/book" private.db add <trees
"$w/book" private.db check
echo "${k}h4h2f3h2" |cmp - <(cut -d, -f1 "$d/0/first.csv")
for i in 0 1 2 3;do
    awk -v r="$i" '(NR-1)%4==r' "$d/0/open" |cmp - <(cut -d, -f1 "$d/$i/trace")
done
for pass in first full;do
    if [[ $pass == first ]];then
        leaves=base;pending=$d/0/open
    else
        leaves=trees;pending=gaps
    fi
    awk '{print $1,0}' "$leaves" "$pending" >"$pass.plan"
    PRIOR_GRAPH=$PWD/$pass.plan "$w/repair" private.db "$k" black 0 1 16 1 "$pass.out"
    [[ ! -s $pass.out/win.tsv ]]
    sort "$pending"|cmp - <(sort "$pass.out/gaps")
    cat "$pass.out/report"
done
[[ $(wc -l <first.out/gaps) == 6 && $(wc -l <full.out/gaps) == 139 ]]
