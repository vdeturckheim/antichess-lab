#!/usr/bin/env bash
# No GPU or tablebase required for replay.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
repo=$(cd "$p/../../../../.." && pwd)
"${CXX:-g++}" -O3 -std=c++20 -I"$repo" "$repo/bench/cluster/critical/campaign/audit.cpp" -o audit
for cohort in sample overlap confirm;do
    d=$p/$cohort
    "$b/check" --positions <"$d/roots" >positions
    cut -f1 positions|cmp - "$d/roots"
    awk 'NF!=5||a[$1]++{exit 1}{print $1}' "$d/probes.tsv"|cmp - "$d/roots"
    gzip -dc "$d/answers.tsv.gz" >answers
    "$b/check" <answers >signs
    ./audit <answers |cmp - signs
    cut -f1,2 signs |sort |cmp - <(cut -f2,3 "$d/by-arm.tsv"|sort -u)
    awk 'NR==FNR{a[$1];next}!($1 in a){exit 1}' "$d/roots" signs
    # Validate the recorded number of unique checked parents, independently
    # for each arm. The second pass on sample reproduced each signed set.
    for csv in "$d"/*.csv;do
        awk -F'[\t,]' -v n="$(wc -l <positions)" '
            FILENAME==ARGV[1]{if(seen[$1,$2]++)exit 1;total[$1]++;next}
            FNR==1{next}
            !($2 in total)||total[$2]!=$8||$3!=n||$9<=0{exit 1}
            {delete total[$2]}END{if(length(total))exit 1}' "$d/by-arm.tsv" "$csv"
    done
    awk 'FILENAME==ARGV[1]{pn[$1]=$2;dn[$1]=$3;next}
         $1=="cpu"{all++;if((pn[$2]<=dn[$2]?1:-1)==$3)matched++}
         END{print "GPU direction agrees with",matched+0,"of",all,"CPU results"}' "$d/probes.tsv" "$d/by-arm.tsv"
done
cat "$p"/{sample,confirm}/roots|sort|uniq -d >overlap
test ! -s overlap
echo PASS
