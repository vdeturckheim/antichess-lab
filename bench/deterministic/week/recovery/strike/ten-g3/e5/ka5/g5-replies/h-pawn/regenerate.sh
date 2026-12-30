#!/usr/bin/env bash
# WDL must point at compatible local antichess WDL and DTZ directories.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
pilot=$(realpath "${1:?path to a built pilot directory}")
: "${WDL:?set WDL to your local antichess WDL and DTZ directories}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
read -r key flag < "$d/manifest"
test "$flag" = 1
zstd -qdc "$d/plan.zst" > "$tmp/plan"
PILOT_SIDE=white PILOT_SIGN=1 "$pilot/finish" "$key" "$tmp/plan" 189000000 "$tmp/result"
zstd -qdc "$d/strategy.zst" | cmp - "$tmp/result/1.dag"
echo 'The candidate move stream matches the archive. Use replay.sh for independent verification.'
