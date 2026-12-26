#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
d=bench/cost-wdl
awk -F'\t' '$1=="mustwin"&&!seen[$2]++{print ++n,$2}' proving-c4/rc1/{e5/ba4,h5/rc8,h4}/frontier.tsv >"$tmp/tasks"
c++ -O3 -std=c++23 bench/learn-cost/audit.cpp -o "$tmp/check"
for seed in 89 201;do
    log="$d/$seed/live.csv"
    gzip -dc "$d/$seed/choices.tsv.gz" | "$tmp/check" "$tmp/tasks" "$log"
    awk -F, 'NR>1 {n[$1,$2]+=($6>0);s[$1,$2]+=$5}
        END {
        for(a in s)if(s[a]<1999901||s[a]>2000000)exit 1
        for(i=0;i<5;i++) print i,n[i,"learned"],n[i,"augmented"]}' "$log"
done
# The prior seed-89 study used exactly the same control.
diff <(grep ',learned,' bench/learn-cost/live.csv) <(grep ',learned,' "$d/89/live.csv")
