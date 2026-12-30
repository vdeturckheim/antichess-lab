#!/usr/bin/env bash
# Re-run all recorded submissions of one type, or supply one ID.
# CPU IDs are directories relative to a fresh output directory.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
out=$(realpath -m "$2")
mode=$3
id=${4:-all}
mkdir "$out"
cd "$out"
count=0
case "$mode" in
cpu)
    while read -r label key color slots profile scale height expanded used trees open rest; do
        [[ $label == run ]] && continue
        [[ $id == all || $label == "$id" ]] || continue
        count=$((count+1))
        mkdir -p "$(dirname "$label")"
        "$b/jobs/split" "$key" "$color" "$slots" "$profile" "$scale" "$height" \
            "$label.gaps" >"$label.trees" 2>"$label.log"
        cut -d, -f1-5 "$label.log" | cmp - <(echo "$key,$expanded,$used,$trees,$open")
        "$b/check" <"$label.trees" >"$label.signs"
        "$b/bits" <"$label.trees" | cmp - "$label.signs"
        cat "$label.log"
    done <"$d/cpu.tsv"
    ;;
gpu)
    : "${SCOUT_OWNER:?Pass an idle resident GPU scout directory in SCOUT_OWNER}"
    gzip -dc "$d/scores.tsv.gz" >scores
    while read -r label policy round cap rest; do
        [[ $label == run || $round != 1 ]] && continue
        [[ $id == all || $label == "$id" ]] || continue
        count=$((count+1))
        awk -v run="$label" '$1==run{print $2}' scores >"$label.in"
        SCOUT_POLICY="$policy" "$b/scout" "$SCOUT_OWNER" "$b/check" "$b/bits" "$label" "$cap" <"$label.in"
        cat "$label/rounds.tsv"
    done <"$d/gpu.tsv"
    ;;
*) exit 2 ;;
esac
(( count > 0 ))
