#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
cd "$t"
for mode in plain small staged cuda hybrid native;do
    for rank in 0 1 2 3;do
        p=$d/$rank/$mode
        read -r label n trials expanded seconds <"$p/measurement"
        [[ $label == "$mode" && $(wc -l <"$p/wins") == "$n" ]]
        awk -v n="$trials" -v sum="$expanded" -F, '{s+=$2} END{exit NR!=n||s+0!=sum}' "$p/cpu.csv"
        cut -f1 "$p/manifest" |cmp - "$d/../../next16/queen.open"
        awk 'NF!=3||$2!=($3==0){exit 1}$2==1{print $1}' "$p/manifest" >present
        awk 'NF!=6||$2!=1{exit 1}{print $1}' "$p/wins"|cmp - present
        cmp "$d/0/$mode/wins" "$p/wins"
        echo "$seconds" >>"$mode"
    done
    sort -n "$mode" |awk -v label="$mode" -v n="$n" 'NR==2||NR==3{s+=$1}
        END{printf "%s %d %.6f\n",label,n,s/2}'
done
