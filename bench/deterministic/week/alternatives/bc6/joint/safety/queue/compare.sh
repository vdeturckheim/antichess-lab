#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C WDL_PIECES=6
[[ $# == 3 ]] || { echo 'usage: compare.sh FLAT_BIN INDEXED_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
# Keep input validation, order and byte comparison identical to the
# earlier trial. Here the first binary is flat and the second indexed.
bash "$d/../compare.sh" "$1" "$2" "$3" > /dev/null
cmp "$3/1.log" "$3/2.log"
cmp "$3/2.log" "$3/3.log"
cmp "$3/3.log" "$3/4.log"
awk 'BEGIN{FS=OFS="\t"} NR>1{$2=$2=="base" ? "flat" : "indexed"} {print}' \
    "$3/times.tsv" >"$3/indexed.tsv"
cat "$3/indexed.tsv"
