#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
unset DISCOUNT ORDER_MOVE
d=$(cd "$(dirname "$0")" && pwd)
mkdir -- "$1"
out=$(cd "$1" && pwd)
bash "$d/build.sh" "$out/bin"
bash "$d/verify.sh" "$out/bin"
cd "$out"
mkdir jobs
echo "key,expanded,slots,certificates,open,seconds" > attempts.csv
n=0
while read -r key cap profile scale; do
    n=$((n + 1))
    bin/split "$key" white "$cap" "$profile" "$scale" 8 "jobs/$n.open" \
        > "jobs/$n.tsv" 2> "jobs/$n.csv"
    cat "jobs/$n.csv" >> attempts.csv
done < "$d/targets.tsv"
cat jobs/*.tsv > pieces.tsv
bin/check < pieces.tsv > pieces.sign
bin/bits < pieces.tsv | cmp - pieces.sign

# Build all parents along these paths. Each promotion uses five bytes.
awk -F'\t' '{
    key=$1
    while (length(key)>25) {
        key=substr(key,1,length(key)-(key~/[1-8]$/?4:5))
        print key
    }
}' pieces.tsv | sort -u > parents.txt
bin/combine parents.txt pieces.tsv | awk -F'\t' 'length($1)==25' > fresh.tsv
gzip -dc "$d/ordinary.tsv.gz" | cmp - fresh.tsv
bin/check < fresh.tsv > fresh.sign
bin/bits < fresh.tsv | cmp - fresh.sign
cat fresh.sign
