#!/usr/bin/env bash
# A recovery run may still run out of budget. Exit 2 keeps a checkpoint.
set -euo pipefail
[[ $# == 4 ]] || { echo 'usage: attempt.sh PILOT_BIN ADAPTER_BIN BUDGET NEW_DIRECTORY' >&2; exit 2; }
: "${WDL:?Set WDL to local antichess table directories}"
d=$(cd "$(dirname "$0")" && pwd)
tools=$(realpath "$1")/white
finish=$(realpath "$2")/finish
mkdir "$4"
out=$(realpath "$4")
k=$(grep 'f7f6$' "$d/../open")
zstd -qdc "$d/pooled.zst" >"$out/plan"
export PILOT_SIDE=white PILOT_MERGE=first
"$finish" "$k" "$out/plan" "$3" "$out/stream" >"$out/cost.tsv" 2>"$out/search.log" || rc=$?
cat "$out/search.log"
if [[ ${rc:-0} == 2 ]]; then
    test -e "$out/stream/checkpoint"
    echo "Open after search. To resume, pass RESUME_DIR=$out/stream with a new output directory."
    exit 2
fi
[[ ${rc:-0} == 0 ]] || exit "$rc"
printf '%s\t1\n' "$k" >"$out/manifest"
for v in verify verifybits; do
    "$tools/$v" "$out/stream" <"$out/manifest" >"$out/$v"
done
cmp "$out/verify" "$out/verifybits"
awk -v k="$k" 'NR!=1||$1!=k||$2!=1{exit 1} END{if(NR!=1)exit 1}' "$out/verify"
cp "$out/verify" "$out/accepted.tsv"
cat "$out/accepted.tsv"
