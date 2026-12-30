#!/usr/bin/env bash
# Rebuild the new third-move result from both legal replies, then
# re-evaluate the proposed opening strategy from an empty directory.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: bash replay.sh WEEK_TOOLS NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
mkdir -- "$2";cd "$2"
g++ -O3 -std=c++23 -I"$repo" "$week/armsprint/census/tree.cpp" -o codec
g++ -O3 -std=c++23 -I"$repo" "$d/extract.cpp" -o extract
zstd -qdc "$d/moves.zst" |./codec decode >tree
sha256sum tree |cut -d' ' -f1|cmp - "$d/decoded.sha256"
check(){
    "$w/check" <"$1" >"$1.sig"
    "$w/bits" <"$1" |cmp - "$1.sig"
}
check tree
cmp tree.sig "$d/sig"
k=xc2c4b7b5c4b5d7d6a2a3
printf '%s\n' "$k" >seed
./extract <tree >children
check children
awk -v k="${k}c8h3" '$2!=1{exit 1}
    $1==k "g1h3" && $3==2122{n++}
    $1==k "g2h3" && $3==234952{p++}
    END{if(NR!=2||n!=1||p!=1)exit 1}' children.sig
# A single child must leave the parent open. Add the remaining proof
# to the same fresh database and require exact upward propagation.
head -1 children |"$w/book" fresh.db add
"$w/settle" fresh.db seed
awk 'NR!=1||$2!=0{exit 1}END{if(NR!=1)exit 1}' roots.tsv
tail -1 children |"$w/book" fresh.db add
"$w/settle" fresh.db seed
"$w/book" fresh.db check
check evidence.tsv
awk -v k="$k" '$1==k||$1==k "c8h3"' evidence.tsv.sig |sort |cmp - <(sort "$d/gain.tsv")
awk -F'\t' -v k="$k" '$1==k' evidence.tsv >new.tsv
check new.tsv
cmp new.tsv.sig "$d/sig"
bash "$week/final/prepare.sh" legacy
"$w/assemble" report legacy new.tsv >coverage.tsv
cmp coverage.tsv "$d/coverage.tsv"
awk '$2=="black"{n++;m+=$4}$2=="unknown"{u++}
    END{if(n!=13||u!=9||NR!=22||m!=1036595)exit 1}' coverage.tsv
if "$w/assemble" build legacy premature.bundle new.tsv >out 2>err;then exit 1;fi
grep -q 'missing arms' err
[[ ! -e premature.bundle ]]
echo 'PASS 3.a3 Bh3, both mandatory captures, 13/22, incomplete root rejected'
