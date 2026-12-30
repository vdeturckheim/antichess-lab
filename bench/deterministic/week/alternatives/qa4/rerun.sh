#!/usr/bin/env bash
# Rebuild the new decision tests without a cache. The earlier opening
# prefix is independently replayed by verify.sh from the supplied proof.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
mkdir -- "$1"
out=$(cd "$1" && pwd)
bin=${QA4_BIN:-$out/bin}
if [[ -z ${QA4_BIN:-} ]]; then
    bash "$d/../../shortcut/build.sh" "$bin"
fi
QA4_BIN="$bin" bash "$d/verify.sh"
cd "$out"
mkdir jobs
tail -n +2 "$d/attempts.csv" |
while IFS=, read -r batch i key goal cap profile scale depth rest;do
    p="jobs/$batch-$i"
    "$bin/split" "$key" "$goal" "$cap" "$profile" "$scale" "$depth" "$p.open" \
        > "$p.tsv" 2>"$p.measure"
    cat "$p.measure" >>fresh.csv
done
first=$(head -n1 "$d/joins.txt")
awk -v first="$first" 'index($1,first)==1' "$d/black.sign" > targets
cat "$d"/{white,promotions,queen}.sign >> targets
cat jobs/*.tsv > pieces.tsv
awk -F'\t' 'FILENAME==ARGV[1]{want[$1]=1;next}
    {k=$1; while (length(k)>69) {
        if(k in want) break
        k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
        print k
    }}' targets pieces.tsv |sort -u > parents
"$bin/combine" parents pieces.tsv > inferred.tsv
awk -F'\t' 'FILENAME==ARGV[1]{want[$1]=1;next}
    $1 in want && (!($1 in best) || length($2)<length(best[$1])){best[$1]=$2}
    END{for(k in best)print k "\t" best[k]}' targets pieces.tsv inferred.tsv |
    sort > fresh.tsv
"$bin/check" <fresh.tsv > fresh.sign
"$bin/bits" <fresh.tsv |cmp - fresh.sign
cut -f1,2 fresh.sign |cmp - <(cut -f1,2 targets|sort)
wc -l fresh.sign
