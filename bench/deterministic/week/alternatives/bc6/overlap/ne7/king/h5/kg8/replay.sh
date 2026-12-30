#!/usr/bin/env bash
# Kg8 and Kf6 share decisions. Regenerate the rank stream first, then
# adjudicate both Kg8 histories from the initial antichess position.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../../../../..")
repo=$(realpath "$week/../../..")
pilot=$week/recovery/strike/ten-g3/pilot
w=$(realpath "$1")
mkdir "$2"
out=$(realpath "$2")
white=${WHITE_DAG_BIN:-$w/white}
if [[ ! -x $white/verifybits ]]; then
    white=$out/white
    bash "$week/recovery/pawn/nh4/build.sh" "$w" "$white"
fi
white=$(realpath "$white")
"${CXX:-g++}" -std=c++23 -O3 -march=native -I"$repo" -I"$pilot" \
    "$pilot/ranks.cpp" -o "$out/ranks"
cd "$out"
k=$(grep 'f7g8$' "$d/../open")
[[ $k == "$(cat "$d/../root")g3g4h5g4h2h3g4h3h1h3f7g8" ]]
alt=${k/b7b5c4b5c8a6b5a6c7c5d2c3/c7c5d2c3b7b5c4b5c8a6b5a6}
[[ $alt != "$k" ]]
printf '%s\t1\n' "$k" "$alt" >manifest
cut -f1,2 "$d/sign.tsv" | cmp - manifest
cut -f1 manifest | "$w/check" --positions | cut -f2- | sort -u >fen
[[ $(wc -l <fen) == 1 ]]
grep -Fxq "$(cat fen)" "$d/README.md"
zstd -qdc "$d/../kf6/reunion/choices.zst" >base
zstd -qdc --patch-from=base "$d/choices.patch.zst" | ./ranks decode white "$k" >1.dag
ln 1.dag 2.dag
head -n1 1.dag | cmp - <(echo g1e2)
for v in verify verifybits; do
    "$white/$v" . <manifest >"$v"
    cmp "$d/sign.tsv" "$v"
done
cat verify
