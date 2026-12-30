#!/usr/bin/env bash
# Every operation below uses only public inputs.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 || ($# == 4 && $4 == --assemble) ]] || { echo "usage: replay.sh WHITE_TOOLS WEEK_TOOLS NEW_DIR [--assemble]" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$d/../../..")
repo=$(realpath "$w/../../..")
white=$(realpath "$1")
tools=$(realpath "$2")
mkdir -- "$3"
cd "$3"
g++ -O3 -std=c++23 -I"$repo" "$w/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
cut -c1-121 "$d/../tips.txt" >keys
cut -f1 "$d/both"|cmp - keys
awk '$2!=1||$4!=3809186||$5!=2442263||$6!=206{exit 1} END{if(NR!=2)exit 1}' "$d/both"
"$tools/check" --positions <keys |cut -f2- >positions
[[ $(sort -u positions|wc -l) == 1 ]]
mkdir proof
zstd -qdc "$d/top.zst" |./ranks decode white "$(head -1 keys)" >proof/1.dag 2>pack
cmp pack "$d/pack"
ln proof/1.dag proof/2.dag
awk '{print $1"\t1"}' keys >request
for v in verify verifybits;do
    "$white/$v" proof <request |cmp - "$d/both"
done
echo 'Verified the White win against 15...Nf6 under both histories.'
if [[ $# == 4 ]];then
    bash "$d/assemble.sh" "$white" "$tools" ./ranks rebuilt
    cmp proof/1.dag rebuilt/complete/1.dag
    echo 'Rebuilt the same stream from 21 graphs and eight smaller trees.'
fi
