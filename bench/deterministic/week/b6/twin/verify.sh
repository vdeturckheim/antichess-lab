#!/usr/bin/env bash
# Replay both histories and print the open candidate keys to stdout.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bin=${B6_BIN:-$tmp/bin}
if [[ -z ${B6_BIN:-} ]]; then
    bash "$d/../../shortcut/build.sh" "$bin"
fi
c++ -std=c++23 -O3 "$repo/bench/frontier/expand.cpp" -o "$tmp/expand"
base=$(cat "$d/../open.txt")
gzip -dc "$d/ordinary.tsv.gz" > "$tmp/first"
: > "$tmp/rebuilt"
while IFS=, read -r key rest; do
    if [[ "$key" == key ]]; then continue; fi
    "$bin/split" "$key" black 940000 14 4 8 "$tmp/gaps" >> "$tmp/rebuilt" 2>> "$tmp/stats"
    test ! -s "$tmp/gaps"
done < "$d/attempts.csv"
cmp "$tmp/first" "$tmp/rebuilt"

sed "s/^${base}b2b3a4b3/${base}b2b4a4b3/" "$tmp/first" > "$tmp/second"
printf '%s\n' "${base}b2b3a4b3" "${base}b2b4a4b3" |
    "$bin/check" --positions > "$tmp/positions"
[[ $(cut -f2 "$tmp/positions" | sort -u | wc -l) == 1 ]]
"$tmp/expand" < "$tmp/positions" | cut -f1 | sort > "$tmp/all"
cat "$tmp/first" "$tmp/second" > "$tmp/both"
"$bin/check" < "$tmp/both" > "$tmp/sign"
"$bin/bits" < "$tmp/both" | cmp - "$tmp/sign"
awk '$2!=1{exit 1} {n+=$3} END{if(NR!=40 || n!=2012)exit 1}' "$tmp/sign"
cut -f1 "$tmp/sign" | sort > "$tmp/closed"
comm -23 "$tmp/all" "$tmp/closed" > "$tmp/open"
[[ $(wc -l < "$tmp/all") == 64 && $(wc -l < "$tmp/open") == 24 ]]
echo "Each prefix has 20 verified Black wins and 12 open White choices" >&2
cat "$tmp/open"
