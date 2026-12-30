#!/usr/bin/env bash
# Optional regeneration. WDL is a colon-separated list of table directories.
set -euo pipefail
export LC_ALL=C WDL_PIECES=6
: "${WDL:?set WDL to the local table directories}"
unset D5_NO_SHARE BISHOP_FILTER DISCOUNT WITNESS_POOL WITNESS_LOG
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
rank=$(realpath "$2/rank")
mkdir "$3"
cd "$3"
i=0
while read -r key present slots profile scale; do
    ((++i))
    [[ $present == 1 ]]
    "$rank" "$key" "$slots" "$profile" "$scale" >"$i.partial" 2>>counters
    gzip -dc "$p/cuts/$i.dag.gz"|cmp - "$i.partial"
    mv "$i.partial" "$i.dag"
done < <(paste "$p/cuts/manifest" "$p/cuts/search")
cmp counters "$p/cuts/counters"
"$w/verify-dag" . <"$p/cuts/manifest" >sign
"$w/verify-dag-bits" . <"$p/cuts/manifest" |cmp - sign
cmp sign "$p/cuts/sign"
cat sign
