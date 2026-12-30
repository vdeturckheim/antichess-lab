#!/usr/bin/env bash
# Inputs hold ranks among legal White moves. No endgame files are read here.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_SKIP JOIN_MATERIAL JOIN_REOPEN JOIN_COUNTER
[[ $# == 2 ]] || { echo 'usage: assemble.sh WHITE_TOOLS NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
h=$(realpath "$d/../../..")
w=$(realpath "$h/../../../../../..")
repo=$(realpath "$w/../../..")
white=$(realpath "$1")
mkdir -- "$2"
cd "$2"
mkdir parts
g++ -std=c++23 -O3 -march=native -I"$repo" "$w/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
k=$(cat "$h/root")g3g4h5g4h2h3g4h3h1h3f7g6
m=${k}h3h7g6h7b8c7
zstd -qdc "$d/inputs.zst" >choices
awk -v m="$m" 'NF!=7 || index($1,m)!=1 || seen[$1]++ || $2!=1 || $7!~/^[0-9]+$/ || $7>$5 {exit 1}
    END{if(NR!=66)exit 1}' "$d/components.tsv"
i=0
offset=0
while read -r key sign visits states decisions height size;do
    i=$((i+1))
    dd if=choices bs=1M skip="${offset}B" count="${size}B" status=none |
        ./ranks decode white "$key" >"parts/$i.dag" 2>stats
    printf '%s\t%s\t%s\n' "$states" "$decisions" "$((decisions-size))"|cmp - stats
    offset=$((offset+size))
done <"$d/components.tsv"
[[ $offset == "$(wc -c <choices)" ]]
cut -f1-2 "$d/components.tsv" >manifest
cut -f1-6 "$d/components.tsv" >wanted
if [[ ${CHECK_PARTS:-0} == 1 ]];then
    for v in verify verifybits;do "$white/$v" parts <manifest |cmp - wanted;done
fi
printf '%s\n' "${m}e5e4c7d6" "${m}h7g7c7d7" "${m}h7g7c7d7g5g4e3e4" >graph
"$white/join" "$k" graph /dev/null final manifest parts >gaps
[[ ! -s gaps && -s final/1.dag ]]
printf '%s\t1\n' "$k" >request
"$white/verify" final <request >a
"$white/verifybits" final <request |cmp - a
cmp request <(cut -f1-2 a)
cmp a "$d/sign"
cp a final/sign
cat final/sign
