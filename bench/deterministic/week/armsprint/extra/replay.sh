#!/usr/bin/env bash
# A verified extension of the frozen 9.Rxh2 cut.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: bash replay.sh WHITE_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../..")
repo=$(realpath "$week/../../..")
white=$(realpath "$1")
mkdir -- "$2"
out=$(realpath "$2")
cd "$out"
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
: >new
while read -r f _; do
    mkdir "$f"
    u=$(cut -f1 "$d/$f.sign")
    grep -Fx "$u" "$d/../nh6/open" >>new
    printf '%s\t1\n' "$u" >"$f/manifest"
    zstd -qdc "$d/$f.zst" |./ranks decode white "$u" >"$f/1.dag"
    for v in verify verifybits;do
        "$white/$v" "$f" <"$f/manifest" |cmp - "$d/$f.sign"
    done
done <"$d/requests"
[[ -s new ]]
sort -cu new
comm -23 "$d/../nh6/open" new |cmp - "$d/open"
echo "PASS $(wc -l <new) extra White wins after 9.Rxh2, $(wc -l <"$d/open") Black replies remain"
