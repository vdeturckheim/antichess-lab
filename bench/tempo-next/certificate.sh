#!/usr/bin/env bash
set -euo pipefail
dest=$1
file=$2
m=$3
id=$4
side=$5
pos=$6
depth=$7
name="$m-$id-$side"
fen="$pos $side - - 0 1"
"$dest/export" "$file" "$m" "$fen" dag 2>"$dest/$name.log" | gzip -n -9c >"$dest/proofs/$name.dag.gz"
"$dest/export" "$file" "$m" "$fen" line 2>>"$dest/$name.log" >"$dest/$name.line"
mode=fresh
if [[ "$depth" -ge 100 ]]; then mode=unclocked;fi
answer=$(gzip -dc "$dest/proofs/$name.dag.gz" | "$dest/verify" "$fen" "$mode")
[[ "$(cut -d, -f2 <<<"$answer")" == "$depth" ]]
echo "$name,$mode,$answer,$(cat "$dest/$name.line")" >"$dest/$name.proof"
