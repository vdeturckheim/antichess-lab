#!/usr/bin/env bash
# Replay the ordered paired cohort without access to a live planner.
set -euo pipefail
unset HINTS BOOK FISH
export LC_ALL=C PASSES=2
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
mkdir -- "$2"
cd "$2"
for id in A B C D;do
    gzip -dc "$p/$id-attempts.csv.gz" |awk -F, '$3=="baseline"&&!a[$4]++{print $4}' >"$id.keys"
    [[ $(wc -l <"$id.keys") == 80 ]]
    SCREEN_RATIO=0 bash "$p/../../solve.sh" "$b" "$id.keys" "$id.base" 13000000 "${WORKERS:-3}"
    SCREEN_RATIO=32 bash "$p/../../solve.sh" "$b" "$id.keys" "$id.screen" 13000000 "${WORKERS:-3}"
    cmp "$id.base/status.tsv" "$id.screen/status.tsv"
    gzip -dc "$p/$id-cpu.tsv.gz" |cmp - "$id.screen/proofs.tsv"
done
