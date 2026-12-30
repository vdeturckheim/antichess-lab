#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
awk -F'\t' '
    BEGIN {print "move\tmethod\tseed_s\tpilot_s\tcompletion_s\tverify_s\tverified_total_s\tstates"}
    NF!=26||seen[$2,$3]++{exit 1}
    $24=="-" {print $2"\t"$3"\t"$6"\t"$14"\t-\t-\t-\t-";next}
    {printf "%s\t%s\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%s\n",$2,$3,$6,$14,$18,$20+$22,$6+$14+$18+$20+$22,$24}
    END{if(NR!=21)exit 1}
' "$d"/results/*/search.tsv
