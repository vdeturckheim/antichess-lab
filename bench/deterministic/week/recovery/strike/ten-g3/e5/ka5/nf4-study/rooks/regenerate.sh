#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
pilot=$(realpath "${1:?path to built pilot}")
: "${WDL:?set WDL to your local antichess WDL and DTZ directories}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
zstd -qdc "$d/strategy.tar.zst" |tar -xf - -C "$tmp"
zstd -qdc "$d/plan.tar.zst" |tar -xf - -C "$tmp"
i=0
while read -r key sign;do
    i=$((i+1))
    PILOT_SIGN=1 PILOT_SIDE=white "$pilot/finish" "$key" "$tmp/$i.plan" 118000000 "$tmp/$i"
    cmp "$tmp/$i.dag" "$tmp/$i/1.dag"
done <"$d/manifest"
