#!/usr/bin/env bash
# Verify the two open obligations under a partial Black strategy.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: bash replay.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
white=$(realpath "$2")
mkdir -- "$3"
out=$(realpath "$3")
cd "$out"
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$d/../census/tree.cpp" -o trees
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
zstd -qdc "$d/trees.zst" |./trees decode >trees.tsv
"$w/check" <trees.tsv >trees.sign
"$w/bits" <trees.tsv |cmp - trees.sign
awk '$2!=1 || (length($1)-1)%8!=4{exit 1}{n+=$3}END{if(NR!=112||n!=36343)exit 1}' trees.sign
children=()
for f in bb3 a14x-1 a14x-3 trans whn2;do
    mkdir "$f"
    u=$(cut -f1 "$d/$f.sign")
    printf '%s\t1\n' "$u" >"$f/manifest"
    if [[ $f == whn2 ]];then
        side=white
        v1=$white/verify
        v2=$white/verifybits
        [[ $u == "$(cat "$d/goal")e8d7c6d7a8c8d7c8n" ]]
    else
        side=black
        v1=$w/verify-dag
        v2=$w/verify-dag-bits
        children+=("$f/manifest" "$f")
    fi
    zstd -qdc "$d/$f.zst" | ./ranks decode "$side" "$u" >"$f/1.dag"
    "$v1" "$f" <"$f/manifest" |cmp - "$d/$f.sign"
    "$v2" "$f" <"$f/manifest" |cmp - "$d/$f.sign"
done
# The graph hint specifies ...Qxh3. It cannot close a missing leaf.
"$w/join" "$(cat "$d/key")" "$d/goal" trees.tsv assembled "${children[@]}" >residual
cmp "$d/residual" residual
[[ $(wc -l <residual) == 2 && ! -e assembled/1.dag ]]
echo 'PASS 112 Black trees, four Black DAGs, one White DAG, two Black obligations'
