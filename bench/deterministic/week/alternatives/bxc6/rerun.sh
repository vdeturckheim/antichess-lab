#!/usr/bin/env bash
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
cat jobs/*.tsv >pieces.tsv

# A transfer is a proposed strategy only. Compare the reconstructed board
# and then replay every copied proof at its actual destination history.
while read -r src dst; do
    printf '%s\n' "$src" "$dst" |"$bin/check" --positions |cut -f2 |sort -u >states
    test "$(wc -l <states)" -eq 1
    awk -v src="$src" -v dst="$dst" 'index($1,src)==1 {print dst substr($0,length(src)+1)}' \
        pieces.tsv >copied
    test -s copied
    cat copied >>pieces.tsv
done <"$d/transfers.txt"

awk -F'\t' '{k=$1;while(length(k)>73){
    k=substr(k,1,length(k)-(k~/[1-8]$/?4:5));print k
}}' pieces.tsv |sort -u >parents
"$bin/combine" parents pieces.tsv >inferred.tsv
awk -F'\t' 'FILENAME==ARGV[1]{want[$1]=1;next}
    $1 in want && !seen[$1]++' "$d/extra.sign" pieces.tsv inferred.tsv |sort >fresh.tsv
"$bin/check" <fresh.tsv >fresh.sign
"$bin/bits" <fresh.tsv |cmp - fresh.sign
cut -f1,2 fresh.sign |cmp - <(cut -f1,2 "$d/extra.sign")
wc -l fresh.sign
