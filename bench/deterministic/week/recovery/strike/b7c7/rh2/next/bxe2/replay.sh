#!/usr/bin/env bash
# Recheck both complete histories. No tablebase or search is used.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo "usage: replay.sh WHITE_BIN NEW_DIRECTORY" >&2; exit 1; }
p=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$p/../../../../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
v=$(realpath "$1")
mkdir -- "$2"
cd -- "$2"
mapfile -t keys < <(cut -f1 "$p/manifest")
[[ ${#keys[@]} == 2 && ${keys[0]} != "${keys[1]}" ]]
printf '%s\t1\n' "${keys[@]}" |cmp - "$p/manifest"
zstd -qdc "$p/white.zst" >1.dag
ln 1.dag 2.dag
[[ $(head -1 1.dag) == g1e2 ]]
for bin in verify verifybits; do
    "$v/$bin" . <"$p/manifest" >"$bin.tsv"
    cmp "$bin.tsv" "$p/sign.tsv"
    awk 'NF!=6 || $2!=1 {exit 1} END{if (NR!=2) exit 1}' "$bin.tsv"
done
cat verify.tsv

# Use only the board and blocker helpers from the earlier proof.
# Do not inherit that proof's allowlist, history or strategy.
awk '
    /^#ifdef USE_BITS/ && !active {active=1}
    /^set<string> known;/ {print "}"; done=1; exit}
    active {print}
    END {if(!done)exit 1}
' "$p/../material/nonloss.cpp" >material.inc
zstd -qdc "$p/black.zst" >policy
head -1 "$p/stem" >short
head -c 1 policy >byte
for bin in squares bits; do
    cc=("${CXX:-g++}" -std=c++23 -O3 -I"$repo" -I.)
    if [[ $bin == bits ]]; then cc+=(-DUSE_BITS); fi
    "${cc[@]}" "$p/hold.cpp" -o "$bin"
    for i in 0 1; do
        "./$bin" "${keys[i]}" "${keys[1-i]}" "$p/stem" <policy >"$bin.$i.log"
        cmp "$bin.$i.log" "$p/hold.stats"
    done
    if "./$bin" "${keys[@]}" short <policy >bad 2>&1; then exit 1; fi
    if "./$bin" "${keys[@]}" "$p/stem" <byte >bad 2>&1; then exit 1; fi
done
cat squares.0.log
echo 'Both orders verified. White wins with 14.Nxe2. Black can hold after 14.Bxe2.'
