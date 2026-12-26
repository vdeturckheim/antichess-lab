#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
for tag in full force2 force3 force4 ep5 ep6;do
 awk -F'\t' -v t="$tag" '{f="build/frontier/"t"/"NR".csv";if((getline x<f)!=1)exit 1;close(f);if(x~/^win/)print}' "$d/$tag.tsv"
done >"$d/winners.tsv"
"$d/expand" <"$d/winners.tsv" >"$d/winchildren.tsv"
awk -F'\t' 'NR==FNR{n[substr($1,1,length($1)-4)]++;next}
{a=n[substr($1,1,length($1)-4)];if(a>=2 && a<=4 && !seen[$2]++)print}' "$d/winchildren.tsv" "$d/winchildren.tsv" >"$d/choices.tsv"
export COMPACT=$d/four-wide
TARGET_COLOR=mover bash bench/frontier/deep.sh choices 4000000 14 8 2 "$d/choices.tsv"
