#!/usr/bin/env bash
# In-memory training predictions and a second pass through the serialized models must agree.
set -euo pipefail
cd "$1"
for fold in rook other;do
    awk -F, -v fold="$fold" '
        NR==FNR { if(NR>1) {hits[$1]=$4; recall[$1]=$12; loss[$1]=$6} next }
        $1==fold && ($2 in hits) {
            d=$9-loss[$2]
            if($4!=hits[$2] || $7!=recall[$2] || d*d>1e-14) exit 1
            ++count
        }
        END {if(count!=2)exit 1}
    ' "$fold.csv" results.csv
done
