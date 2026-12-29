#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../../../.." && pwd)
bin=$(realpath "${1:?supply a deterministic binary directory}")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
d="$repo/bench/deterministic"
"${CXX:-g++}" -std=c++20 -O3 -I"$repo" "$repo/bench/cluster/critical/campaign/audit.cpp" -o "$work/audit"
gzip -dc "$here/sources.tsv.gz" >"$work/sources"
bash "$here/reduce.sh" "$bin" "$d/results/last.txt" "$work/sources" "$work/pass"
"$work/audit" <"$work/pass/evidence" |cmp - "$work/pass/verified"
awk -F'\t' '{n+=$3}
  length($1)==37&&$2==1{parents++}
  END{if(NR!=207 || parents!=70 || n!=707759)exit 1}' "$work/pass/verified"
gzip -dc "$here/extra.tsv.gz" >"$work/extra"
"$work/audit" <"$work/extra" |awk -F'\t' '$2!=1{exit 1}{n+=$3}END{if(NR!=40||n!=2081)exit 1}'
echo PASS
