#!/usr/bin/env bash
# Populate a fresh directory, exposing book.tsv only after all replay checks.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]] || { echo 'usage: build.sh NEW-DIRECTORY' >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../../.." && pwd)
mkdir -- "$1"
cd "$1"
tmp=$(mktemp -d .import.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
compile(){ "${CXX:-c++}" -O3 -std=c++20 -I"$repo" "$@"; }
compile "$here/../check.cpp" -o "$tmp/check"
compile "$here/../reuse/graft.cpp" -o "$tmp/graft"
compile "$here/b4.cpp" -o "$tmp/b4"
book="$tmp/book.tsv"
add(){
    printf '%s\t' "$1" >>"$book"
    gzip -dc "$repo/$2" >>"$book"
}
add xd2d3 human/proofs/d3.json.gz
add xd2d4 human/proofs/d4.json.gz
add xe2e4 human/proofs/e4.json.gz
add xb1c3 bench/results/pressure/Nc3.json.gz
add xg1f3 bench/hard-search/proofs/Nf3.json.gz
add xf2f4 bench/hard-search/proofs/f4.json.gz
add xh2h4 bench/hard-search/proofs/h4.json.gz
gzip -dc "$repo/bench/hard-search/proofs/b4-whole-tree.dag.gz" >"$tmp/b4.dag"
"$tmp/b4" "$tmp/b4.dag" >>"$book" 2>b4-report.tsv || { cat b4-report.tsv >&2;exit 1; }
"$tmp/check" <"$book" >verified.tsv
awk -F'\t' 'NR<=7{print;next}
    $1 !~ /^xb2b4.+/ || $3>100000 {exit 1}
    {nodes+=$3}
    END{if(NR<=7 || NR>263 || nodes>500000)exit 1}' verified.tsv >roots.tsv
diff -u "$here/roots.tsv" roots.tsv

# Require the seven full openings among all 20 legal first moves, plus one
# internal subtree, and make sure no sampled b4 line passed as a full root.
cp "$here/../openings.txt" "$tmp/requests"
echo xe2e4b7b5 >>"$tmp/requests"
"$tmp/check" --positions <"$tmp/requests" >targets.tsv
"$tmp/graft" "$book" targets.tsv >"$tmp/reused"
"$tmp/check" <"$tmp/reused" >reused.tsv
{ cat roots.tsv;printf 'xe2e4b7b5\t-1\t237\n'; } | sort >"$tmp/expected"
sort reused.tsv | diff -u "$tmp/expected" -
(cd "$tmp" && sha256sum -c "$here/book.sha256")
mv "$book" book.tsv
wc -lc book.tsv
