#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1 PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=14 PILOT_PRUNE=6
unset PILOT_RESUME_MOVES PILOT_RESUME_PREFIX PILOT_MERGE
: "${WDL:?set WDL to the local tables}"
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$1")
mkdir "$2";cd "$2"
i=0
while read -r key sign rest;do
    ((++i))
    test "$sign" = 1
    case "$i" in
        1) stem=qa5 ;;
        2) stem=qc7 ;;
        *) exit 1 ;;
    esac
    "$p/pilot" "$key" 4 18700000 14 6 >"$stem.plan" 2>"$stem.search"
    "$p/finish" "$key" "$stem.plan" 29000000 "$stem" >"$stem.finish" 2>"$stem.log"
    zstd -qdc "$d/$stem.zst"|cmp - "$stem/1.dag"
done <"$d/cuts.sign"
test "$i" = 2
