#!/usr/bin/env bash
set -eu
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
printf 'last\t8/8/8/8/8/8/p7/K7 w - - 0 1\n8/8/8/8/8/p7/P7/8 w - - 0 1\nrnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1\n' >"$d/input"
"$1" 4096 0 <"$d/input" >"$d/out"
test "$(wc -l < "$d/out")" -eq 3
sed -n 1p "$d/out" >"$d/one"
sed -n 2p "$d/out" >"$d/two"
"$2" "$(head -1 "$d/input"|cut -f2)" "$d/one" |grep -q '^loss,2$'
"$2" "$(sed -n 2p "$d/input")" "$d/two" |grep -q '^win,1$'
tail -1 "$d/out"|grep -q '^{"outcome":"unknown"}$'
"$1" 4096 50 pressure <"$d/input" >"$d/weighted"
cmp "$d/weighted" "$d/out"
