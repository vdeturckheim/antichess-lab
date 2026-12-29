#!/usr/bin/env bash
# Plan from exact evidence, run a fixed number of obligations, compose and replay.
set -euo pipefail
export LC_ALL=C
[[ $# -ge 4 && $# -le 6 ]] || { echo 'usage: round.sh bin roots.txt NEW_DIR limit [slots [workers]]' >&2; exit 2; }
bin=$(realpath "$1")
roots=$2
out=$3
limit=$4
[[ $limit =~ ^[0-9]+$ && ( -z ${HINTS:-} || -z ${FISH:-} ) ]]
mkdir -- "$out"
"$bin/check" --positions <"$roots" >"$out/roots.tsv"
"$bin/frontier" "$roots" >"$out/positions.tsv"
: >"$out/tried.txt"
prior=(/dev/null)
if [[ -n ${PREVIOUS:-} ]]; then
    test -f "$PREVIOUS/COMPLETE"
    cmp "$PREVIOUS/roots.tsv" "$out/roots.tsv"
    cp -- "$PREVIOUS/tried.txt" "$out/tried.txt"
    prior=("$PREVIOUS/evidence.tsv" "$PREVIOUS/composed.tsv")
fi
cat "${prior[@]}" "${BOOK:-/dev/null}" | "$bin/graft" - "$out/positions.tsv" >"$out/hits.tsv"
if [[ -n ${HINTS:-} ]]; then
    cp -- "$HINTS" "$out/root-hints.tsv"
elif [[ -n ${FISH:-} ]]; then
    "$bin/guide" "$FISH" "${NODES:-10000}" <"$out/roots.tsv" >"$out/root-hints.tsv"
else
    awk '{print $0"\t-"}' "$out/roots.tsv" >"$out/root-hints.tsv"
fi
cut -f1,2 "$out/root-hints.tsv" | cmp - "$out/roots.tsv"
"$bin/frontier" "$roots" "$out/hits.tsv" "$out/root-hints.tsv" >"$out/plan.tsv"
# Only one search per exact history. All parents retain their complete move lists.
awk -F'\t' -v cap="$limit" 'FILENAME==ARGV[1]{seen[$1]=1;next}
    n<cap && !seen[$1]++{print $1;n++}' "$out/tried.txt" "$out/plan.tsv" >"$out/tasks.txt"
cat "$out/tasks.txt" >>"$out/tried.txt"
cp "$out/hits.tsv" "$out/evidence.tsv"
if [[ -s $out/tasks.txt ]]; then
    env -u FISH -u HINTS -u BOOK bash "$(dirname "$0")/solve.sh" "$bin" "$out/tasks.txt" "$out/search" "${5:-2000000}" "${6:-2}"
    cat "$out/search/proofs.tsv" >>"$out/evidence.tsv"
fi
# Include all safe paths, even terminal leaves which need no external witness.
cut -f1 "$out/positions.tsv" >"$out/keys"
"$bin/combine" "$out/keys" "$out/evidence.tsv" >"$out/composed.tsv"
# Retain an existing root even if this round did not rediscover its children.
awk -F'\t' 'FILENAME==ARGV[1]{a[$1]=1;next}
   $1 in a && !seen[$1]++' "$out/roots.tsv" "$out/composed.tsv" "$out/evidence.tsv" >"$out/proofs.tsv"
: >"$out/verified.tsv"
if [[ -s $out/proofs.tsv ]]; then "$bin/check" <"$out/proofs.tsv" >"$out/verified.tsv"; fi
awk -F'\t' 'FILENAME==ARGV[1]{v[$1]=$0;next}
    {print ($1 in v ? v[$1] : $1"\tunknown\t0")}' "$out/verified.tsv" "$out/roots.tsv" >"$out/status.tsv"
touch "$out/COMPLETE"
