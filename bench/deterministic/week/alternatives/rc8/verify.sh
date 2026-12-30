#!/usr/bin/env bash
# From 9.bxc6, split all replies into verified White wins and explicit gaps.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
repo=$(cd "$d/../../../../.." && pwd)
bin=${QA4_BIN:-$t}
flags=(-O3 -std=c++23 -I"$repo")
if [[ -z ${QA4_BIN:-} ]]; then
    c++ "${flags[@]}" "$d/../../../check.cpp" -o "$bin/check"
    c++ "${flags[@]}" "$d/../../shortcut/bits.cpp" -o "$bin/bits"
fi
c++ "${flags[@]}" "$repo/bench/frontier/expand.cpp" -o "$t/expand"

gzip -dc "$d/siblings.tsv.gz" >"$t/rows.tsv"
"$bin/check" <"$t/rows.tsv" >"$t/replayed"
"$bin/bits" <"$t/rows.tsv" |cmp - "$t/replayed"
cmp "$d/siblings.sign" "$t/replayed"
root=xc2c4b8c6d1a4b7b5a4b5c6b4b5d7c8d7b1a3b4a2a1a2d7b5c4b5d8d2e1d2c7c6b5c6
printf '%s\n' "$root" |"$bin/check" --positions |"$t/expand" |cut -f1 |sort >"$t/legal"
{ cut -f1 "$t/replayed"; cat "$d/open.txt"; } |sort |cmp - "$t/legal"
awk -v k="$root" '$2!=1 {exit 1} {nodes+=$3;print substr($1,length(k)+1),$3}
    END {print NR,"White wins,",nodes,"verified nodes"}' "$t/replayed"
echo "Unresolved Black replies"
"$bin/check" --positions <"$d/open.txt"
