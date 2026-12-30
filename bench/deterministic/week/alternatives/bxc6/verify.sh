#!/usr/bin/env bash
# Validate complete ninth-move results and the partial 10.b3 strategy.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../../.." && pwd)
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
bin=${QA4_BIN:-$t}
flags=(-std=c++23 -O3 -I"$repo")
if [[ -z ${QA4_BIN:-} ]]; then
    c++ "${flags[@]}" "$d/../../../check.cpp" -o "$t/check"
    c++ "${flags[@]}" "$d/../../shortcut/bits.cpp" -o "$t/bits"
fi
QA4_BIN="$bin" bash "$d/../rc8/verify.sh" >"$t/previous"
gzip -dc "$d/extra.tsv.gz" >"$t/extra.tsv"
"$bin/check" <"$t/extra.tsv" >"$t/checked"
"$bin/bits" <"$t/extra.tsv" |cmp - "$t/checked"
cmp "$t/checked" "$d/extra.sign"
{ awk 'length($1)==73{print $1}' "$t/checked"; cat "$d/open.txt"; } |sort |cmp - "$d/../rc8/open.txt"
c++ "${flags[@]}" "$repo/bench/frontier/expand.cpp" -o "$t/expand"
branch=$(awk '$1~/h7h5$/{print $1 "b2b3"}' "$d/open.txt")
printf '%s\n' "$branch" |"$bin/check" --positions |"$t/expand" |cut -f1 |sort >"$t/legal"
{ awk 'length($1)>73 {print $1}' "$t/checked"; echo "${branch}g8h6"; } |sort |cmp - "$t/legal"
awk '$2!=1{exit 1}{print substr($1,70),$3;sum+=$3} END{print NR,"new White wins,",sum,"nodes"}' "$t/checked"
echo 'Remaining Black replies'
"$bin/check" --positions <"$d/open.txt"
