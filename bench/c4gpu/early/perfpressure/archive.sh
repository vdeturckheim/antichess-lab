#!/usr/bin/env bash
# Archived path selections are not synchronized live frontiers.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../.." && pwd)}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
"${CXX:-g++}" -std=c++20 -O3 -I"$repo" "$p/overlap.cpp" -o overlap
for w in A B C D;do
    gzip -dc "$p/../lanes"/lane-"$w"-*.tsv.gz >"$w.lanes"
    gzip -dc "$p/../auxiliary/$w"/*.tsv.gz >"$w.auxiliary"
    cat "$p/../revisit/$w"/revisit*.tsv >"$w.revisit"
    cat "$w".{lanes,auxiliary,revisit} >"$w.all"
done
for study in lanes auxiliary revisit all;do
    ./overlap {A,B,C,D}."$study" | awk -v name="$study" '
      NR==1{if(name=="lanes")print "sample,"$0;next}
      {print name","$0}'
done
