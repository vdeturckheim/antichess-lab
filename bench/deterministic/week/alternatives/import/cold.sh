#!/usr/bin/env bash
# Optional matched cold search, one fresh DFPN process per target.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
tools=$(realpath "$1")
run=$(realpath "$2")
mkdir -- "$3"
cd "$3"
split=$tools/split
if [[ ! -x "$split" ]]; then split=$tools/jobs/split;fi
while IFS= read -r key;do
    "$split" "$key" white 5250000 14 0 8 "$key.gaps" >"$key.tsv" 2>>cold.csv
    awk -F'\t' -v k="$key" '$1==k' "$key.tsv" >>wins
done <"$run/covered"
"$tools/check" <wins >cold.tsv
"$tools/bits" <wins |cmp - cold.tsv
awk -F'\t' '$2!=1{exit 1}{print $1}' cold.tsv >keys
comm -23 "$run/covered" keys >missed
cat missed
cmp <(cut -d, -f1-5 "$d/cold.csv") <(cut -d, -f1-5 cold.csv)
cmp "$d/cold.tsv" cold.tsv
