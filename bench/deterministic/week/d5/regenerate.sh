#!/usr/bin/env bash
# Replay the fixed successful search jobs from an empty book. Time columns
# in search.tsv describe the original run and are never solver inputs.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir "$2"
out=$(realpath "$2")
cd "$out"
: >black
: >white
cut -f2-4 "$d/search.tsv" | sort -u >batches
while read -r cap profile side; do
    color=white
    if ((side)); then color=black; fi
    awk -v c="$cap" -v p="$profile" -v s="$side" '$2==c && $3==p && $4==s {print $1}' \
        "$d/search.tsv" >keys
    "$bin/survey" fresh.db "$cap" "$profile" 4 "$side" <keys >rows 2>>search.log
    cut -f1 rows | cmp - keys
    cat rows >>"$color"
done <batches
for color in black white; do
    sort "$color" | gzip -n -9 >"$color.tsv.gz"
    gzip -dc "$d/$color.tsv.gz" | cmp - <(gzip -dc "$color.tsv.gz")
done
bash "$d/verify.sh" "$bin" "$out"
if [[ ${3:-} == --probes ]]; then
    head -n4 "$d/probes.tsv" | cut -f1 | "$bin/survey" fresh.db 26400000 14 4 1 >hits 2>probe.log
    "$bin/survey" fresh.db 18600000 0 4 0 <"$d/open.txt" >>hits 2>>probe.log
    # A newly solved probe is a reason to revisit the snapshot.
    [[ ! -s hits ]] || { echo 'A probe now has a proof. Inspect hits.' >&2; exit 1; }
    cut -f1-5,7-8 probe.log | cmp - <(cut -f1-5,7-8 "$d/probes.tsv")
fi
