#!/usr/bin/env bash
# Expand the rank streams, then verify the moves from their own full histories.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_SOURCE:-$(realpath "$d/../../../../../../../..")}
repo=$(realpath "$week/../../..")
p="$week/recovery/strike/ten-g3/pilot"
w=$(realpath "$1")
mkdir "$2"
out=$(realpath "$2")
white=${WHITE_DAG_BIN:-$w/white}
if [[ ! -x $white/verifybits ]]; then
    white=$out/white
    bash "$week/recovery/pawn/nh4/build.sh" "$w" "$white"
fi
white=$(realpath "$white")
cc=("${CXX:-g++}" -O3 -std=c++23 -march=native -I"$repo" -I"$week" -I"$p")
"${cc[@]}" "${RANKS_SOURCE:-$p/ranks.cpp}" -o "$out/ranks"
"${cc[@]}" "$d/recover.cpp" -o "$out/recover"
cd "$out"
check() {
    local t=$1
    for v in verify verifybits; do
        "$white/$v" "$t" <"$t/manifest" >"$t/$v"
        cmp "$t/$v" "$2"
    done
}
r=$(grep 'f7f6$' "$d/../../open")
r+=g1e2f6f7e2d4e5d4e3d4f7f6d4d5f6f5d5d6f5f4h3h1g5g4d6d7g4g3b4c6f4e3h1h5e3d2b8c7
echo "$r" | "$w/check" --positions | "$w/expand" | cut -f1 | sort >legal
[[ $(wc -l <legal) == 9 ]]
mkdir dags
cut -f1,2 "$d/sign.tsv" >dags/manifest
i=0
while read -r key sign; do
    ((++i))
    [[ $sign == 1 ]]
    zstd -qdc "$d/$i.zst" | ./ranks decode white "$key" >"dags/$i.dag"
done <dags/manifest
[[ $i == 6 ]]
check dags "$d/sign.tsv"
cut -f1 dags/manifest | sort -u >wins
[[ $(wc -l <wins) == 6 ]]
comm -23 legal wins >pending
cmp pending "$d/open"
[[ $(wc -l <pending) == 3 ]]

# Remove a final move. The 38...Kc2 root is now incomplete, but the
# separately requested subtree was traversed before the interruption.
key=${r}d2c2
[[ $(sed -n '2p' wins) == "$key" ]]
head -n -1 dags/2.dag >interrupted
printf '%s\n%s\n' "$key" "${key}d7d8ng3g2d8b7g2g1k" >requested
./recover "$key" interrupted recovered <requested >selected
printf '%s\t1\n' "${key}d7d8ng3g2d8b7g2g1k" | cmp - selected
cp selected recovered/manifest
check recovered "$d/recovered.tsv"
echo 'Verified 6 of 9 Black replies and recovered the move-41 win from a partial stream.'
