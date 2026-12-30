#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER
[[ $# == 3 ]] || { echo 'usage: forest.sh WHITE_TOOLS REPLAY_DIR NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "$1")
in=$(realpath "$2")
mkdir -- "$3"
cd "$3"
f5=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2b7b5c4b5c8a6b5a6g8h6g2g4h6g4f1d3g4e3d3h7h8h7d2e3h7h2h1h2f7f5e3e4f5e4g1e2e4e3f2e3
c5=${f5}c7c5
mkdir pieces
n=0
j=0
while read -r k sign;do
    j=$((j+1))
    if [[ $k == "$c5"* ]];then
        n=$((n+1))
        ln -s "$in/pieces/$j.dag" "pieces/$n.dag"
        printf '%s\t1\n' "$k" >>manifest
    fi
done <"$in/manifest"
awk -F'\t' -v k="$c5" 'index($1,k)==1' "$in/trees" >trees
[[ $n == 14 && $(wc -l <trees) == 59 ]]
printf '%s\t1\n' "$c5" "${c5}b1c3e8f7" "${f5}e8f7b1c3c7c5" >request
cut -f1 request | "$white/join" --forest "$f5" /dev/null trees complete manifest pieces >out
head -2 request | cmp - <(head -2 out | cut -f1,2)
# The reverse order still records c6 as an EP target. No pawn can take it.
# Try the exact same strategy, then validate it under the new prefix.
if [[ ! -e complete/3.dag ]];then ln complete/2.dag complete/3.dag;fi
cmp complete/{2,3}.dag
for v in verify verifybits; do
    "$white/$v" complete <request >"$v"
done
cmp verify verifybits
cmp verify "$d/result"
cat verify
