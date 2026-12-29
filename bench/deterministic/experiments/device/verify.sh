#!/usr/bin/env bash
# Check the small published Kd8 certificates using both path formats.
set -euo pipefail
export LC_ALL=C
b=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../.." && pwd)
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
"${CXX:-g++}" -std=c++20 -O3 -I"$repo" "$repo/bench/cluster/critical/audit-gains.cpp" -o audit
gzip -dc "$d"/{A,B,C,D}-checked.tsv.gz >later
gzip -dc "$d"/{B,C}-different.tsv.gz >earlier
./audit 8 <earlier >early
./audit 99 <later >late
awk -F, '{s+=$3} END{if(s!=325312)exit 1}' late
cat earlier later |sed 's/^xe8d8/xc2c4b7b5c4b5e7e6b1c3d7d5c3d5d8d5d1c2d5d2e1d2g8e7c2c7b8d7c7a7a8a7b2b4a7a2a1a2c8a6b5a6e8d8/' |"$b/check" >expanded
cat early late |awk -F, '{print ($2=="win"?1:-1)"\t"$3}' |cmp - <(cut -f2,3 expanded)
# A historical prefix repeated a board before the requested subgame.
# Reject the prefix itself before parsing even a dummy certificate.
if printf 'xe8d8d2d3d8e8d3d2h7h6a6a7h8g8a7a8rf7f6\t{}\n' |./audit 1 2>error;then exit 1;fi
grep -qx 'prefix draw risk' error
awk -F, 'NR>1{x=$6","$7;v[x]+=$18;t[x]+=$12;s[x]+=$17;n[x]+=$3}
    END{for(i in n){if(n[i]!=3068)exit 1;print i,n[i],v[i],t[i],s[i]/1e6}}' "$d/factor.csv"
echo PASS
