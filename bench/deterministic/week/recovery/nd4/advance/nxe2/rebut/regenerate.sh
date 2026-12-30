#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1
: "${WDL:?set WDL to the local antichess WDL and DTZ directories}"
d=$(cd "$(dirname "$0")" && pwd)
pilot=$(realpath "${1:?path to the pilot build}")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
zstd -dcq "$d/proofs.tar.zst"|tar -xf - -C "$t"
i=0
while read -r key sign;do
 i=$((i+1))
 test "$sign" = 1
 zstd -dcq "$d/$i.plan.zst" >"$t/plan"
 "$pilot/finish" "$key" "$t/plan" 71100000 "$t/$i.out"
 cmp "$t/$i.out/1.dag" "$t/$i.dag"
done <"$d/manifest"
test "$i" = 11
