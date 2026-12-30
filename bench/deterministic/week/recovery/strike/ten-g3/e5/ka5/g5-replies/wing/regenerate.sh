#!/usr/bin/env bash
# Fresh per-key DFPN searches and the archived ordered proposals.
# Table availability influences completion. Replay alone needs no tables.
set -euo pipefail
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1 WDL_PIECES=6
: "${WDL:?set WDL to local antichess WDL and DTZ directories}"
[[ $# == 1 ]] || { echo "usage: regenerate.sh PILOT_BIN" >&2; exit 1; }
p=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
"${CXX:-g++}" -O2 -std=c++23 -I. "$d/../../shorter-rd2/reduce.cpp" -o "$t/reduce"
read -r key _ <"$d/rd2.sign"
zstd -qdc "$d/rd2-inputs.zst" | "$t/reduce" "$key" "$t/open" >"$t/plan"
[[ ! -s "$t/open" ]]
"$p/finish" "$key" "$t/plan" 60000000 "$t/out"
zstd -qdc "$d/rd2.zst" |cmp - "$t/out/1.dag"
awk '$1~/^bl2\// {print $7}' "$d/attempts.tsv" >"$t/rb"
[[ $(wc -l <"$t/rb") == 23 ]]
while read -r key; do
    WDL_PIECES=0 "$p/white/shared/split" "$key" black 1820000 13 5 1 "$t/open"
done <"$t/rb" |sort >"$t/known"
sort "$d/split/known.tsv" |cmp - "$t/known"
i=0
while read -r key; do
    ((++i))
    WDL_PIECES=0 "$p/white/shared/split" "$key" black 6850000 14 0 4 "$t/open" >"$t/proof"
    cmp "$t/open" "$d/split/$i.gaps"
    cmp "$t/proof" "$d/split/$i.tsv"
done <"$d/split/keys"
