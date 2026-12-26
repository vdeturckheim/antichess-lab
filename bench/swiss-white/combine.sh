#!/usr/bin/env bash
# Pass a UCI stem as the first argument, output path as the second.
set -euo pipefail
source bench/swiss-white/common
stem=$1
p=$(build/paths fen "$start" $stem)
awk -F, -v prefix="$stem " -v d="$d" '$3=="white"&&$5~/^(win|loss|whitegraph)$/&&index($4,prefix)==1{
  print d "/" $1 "/" $2 ($5=="whitegraph"?".dag":".json"),substr($4,length(prefix)+1)
}' "$d"/sw[0-9]*/*.csv |LC_ALL=C sort | build/swiss-join "$p" >"$2.tmp"
"$d/check-white" "$p" "$2.tmp"
mv "$2.tmp" "$2"
