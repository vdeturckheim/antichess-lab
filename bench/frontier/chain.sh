#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
f=bench/frontier
k=$(head -1 "$f/resolve.tsv"|cut -f1)
fen=$(head -1 "$f/resolve.tsv"|cut -f2)
for m in e4c5 b8a6 c5a6 a8d8 d1d8 e7e5 f7g8 h8g8 d8f8 g8f8;do
 printf '%s\t%s\n' "$k" "$fen"
 fen=$(printf '%s\t%s\n' "$k" "$fen" |"$d/expand" | awk -v k="$k$m" '$1==k{print $2,$3,$4,$5,$6,$7}')
 test -n "$fen"
 k=$k$m
done >"$d/chain.tsv"
printf '%s\t%s\n' "$k" "$fen" >>"$d/chain.tsv"
export ROOTS="$d/chain.tsv"
for step in '11 g1h3' '9 d8f8' '7 f7g8' '5 d1d8' '3 c5a6' '1 e4c5';do
 bash "$f/lift.sh" $step chain chain deeper3 depth2
done
