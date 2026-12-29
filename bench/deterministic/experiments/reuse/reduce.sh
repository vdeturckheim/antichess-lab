#!/usr/bin/env bash
# A frozen, replay-only pass using an explicit list of target roots and source
# proofs. Searches optional. No writes to a running worker.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 ]] || { echo "usage: reduce.sh BIN ROOTS SOURCES NEW_DIR" >&2; exit 2; }
bin=$(realpath "$1")
roots=$(realpath "$2")
source=$(realpath "$3")
repo=$(cd "$(dirname "$0")/../../../.." && pwd)
mkdir -- "$4"
cd "$4"
"${CXX:-g++}" -std=c++20 -O3 -I"$repo" "$repo/bench/deterministic/experiments/reuse/shape.cpp" -o shape
"$bin/frontier" "$roots" >targets
"$bin/graft" "$source" targets >exact
awk -F'\t' 'FILENAME=="exact"{k[$1]=1;next}!k[$1]{print $1}' exact targets >pending
./shape pending <"$source" >shape.tsv
cat exact shape.tsv >all
awk -F'\t' 'FILENAME==ARGV[1]{p[$1]=1;roots[$1]=1;next}
    {k=substr($1,1,length($1)-($1~/[1-8]$/?4:5));if(k in roots)p[$1]=1}
    END{for(k in p)print k}' "$roots" targets | sort >parents
"$bin/combine" parents all >joined
cat all joined |awk -F'\t' '!seen[$1]++' >evidence
"$bin/check" <evidence >verified
"$bin/frontier" "$roots" evidence >remaining
# Keep all histories for replay. Search one representative per exact FEN first.
awk -F'\t' 'FILENAME=="targets"{fen[$1]=$2;next}!seen[fen[$1]]++{print $1}' targets remaining >representatives
wc -l targets exact shape.tsv joined verified remaining representatives
