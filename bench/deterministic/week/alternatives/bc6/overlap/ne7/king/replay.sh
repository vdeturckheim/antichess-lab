#!/usr/bin/env bash
# Test the two knight wins and the Nd5 split under five full histories.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
white=${WHITE_DAG_BIN:-$w/white}
if [[ ! -x $white/verifybits ]]; then
    white=$(realpath "$2")/white
    bash "$d/../../../../../recovery/pawn/nh4/build.sh" "$w" "$white"
fi
white=$(realpath "$white")
cd "$2"
moves(){ "$w/check" --positions | "$w/expand" | cut -f1 | sort; }
trees(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" | cmp - "$1.sign"
    awk '$2!=1 || seen[$1]++{exit 1}' "$1.sign"
}
k=$(cat "$d/../root")c4f7e8f7h3g1
src=${k}f7g8a6a7g8f7c3c4
zstd -qdc "$d/../trees.zst" | grep "^${src}" >fifteen
zstd -qdc "$d/nd5.zst" >siblings
trees siblings
cmp siblings.sign "$d/nd5.tsv"
[[ $(wc -l <fifteen) == 15 && $(wc -l <siblings) == 12 ]]
mkdir plans
for i in 1 2; do
    zstd -qdc "$d/$i.dag.zst" >"$i.source"
done
[[ $(head -1 1.source) == g3g4 && $(head -1 2.source) == c4b5 ]]
i=0
for a in g8 e6 e8 f6 g6; do
    p=${k}f7${a}a6a7${a}f7c3c4
    "$w/check" --positions <<<"$p" | cut -f2 >>aliases
    sed "s/^${src}/$p/" fifteen >trees
    trees trees
    sed "s/^${src}/$p/" siblings >nd5
    trees nd5
    d5=${p}e7d5
    moves <<<"$d5" | cmp - <(echo "${d5}c4d5")
    { cut -f1 nd5.sign; echo "${d5}c4d5g7g5"; } | sort | cmp - <(moves <<<"${d5}c4d5")
    {
        cut -f1 trees.sign
        printf '%s\n' "$d5" "${p}e7g6" "${p}e7g8"
    } | sort | cmp - <(moves <<<"$p")
    sed "s/^${src}/$p/" "$d/dags.tsv" >>expected
    for j in 1 2; do
        i=$((i+1))
        ln "$j.source" "plans/$i.dag"
    done
    printf '%s\t1\n' "${p}e7g6" "${p}e7g8" >>plans/manifest
done
[[ $(sort -u aliases | wc -l) == 1 && $i == 10 ]]
for verifier in verify verifybits; do
    "$white/$verifier" plans <plans/manifest >"$verifier.tsv"
    cmp "$verifier.tsv" expected
done
cat expected

source "$d/deeper.sh"
