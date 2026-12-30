#!/usr/bin/env bash
# Re-run selected searches. Reuse the earlier Re8 proof and nine already
# verified Black replies to the bishop promotion from the previous study.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
mkdir -- "$1"
out=$(cd "$1" && pwd)
bin=${QA4_BIN:-$out/bin}
if [[ -z ${QA4_BIN:-} ]]; then
    CERT_NODES=2000000 bash "$d/../../shortcut/build.sh" "$bin"
fi
QA4_BIN="$bin" bash "$d/verify.sh"
cd "$out"
mkdir jobs
tail -n +2 "$d/attempts.csv" |
while IFS=, read -r batch i key goal cap profile scale depth rest; do
    p="jobs/$batch-$i"
    "$bin/split" "$key" "$goal" "$cap" "$profile" "$scale" "$depth" "$p.open" \
        > "$p.tsv" 2>"$p.measure"
    cat "$p.measure" >>fresh.csv
done
gzip -dc "$d/../qa4/queen.tsv.gz" > pieces.tsv
gzip -dc "$d/../qa4/promotions.tsv.gz" |
    awk -F'\t' 'length($1)==90 && substr($1,82,5)=="d7c8b"' >>pieces.tsv
test "$(wc -l <pieces.tsv)" -eq 10
cat jobs/*.tsv >>pieces.tsv

# A promotion takes five UCI characters. Keep complete opening histories.
awk -F'\t' 'FILENAME==ARGV[1]{want[$1]=1;next}
    substr($1,1,73) in want {
        k=$1
        while(length(k)>73) {
            k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
            print k
        }
    }' "$d/siblings.sign" pieces.tsv |sort -u >parents
"$bin/combine" parents pieces.tsv >inferred.tsv
awk -F'\t' 'FILENAME==ARGV[1]{want[$1]=1;next}
    $1 in want && (!($1 in best) || length($2)<length(best[$1])){best[$1]=$2}
    END{for(k in best)print k "\t" best[k]}' "$d/siblings.sign" pieces.tsv inferred.tsv |
    sort >fresh.tsv
"$bin/check" <fresh.tsv >fresh.sign
"$bin/bits" <fresh.tsv |cmp - fresh.sign
cut -f1,2 fresh.sign |cmp - <(cut -f1,2 "$d/siblings.sign")
wc -l fresh.sign
