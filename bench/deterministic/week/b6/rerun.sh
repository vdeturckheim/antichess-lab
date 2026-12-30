#!/usr/bin/env bash
# Regenerate the partial strategy using only the 97 selected searches.
set -euo pipefail
export LC_ALL=C
unset DISCOUNT ORDER_MOVE
d=$(cd "$(dirname "$0")" && pwd)
if [[ $# != 1 ]]; then
    echo 'usage: rerun.sh new-directory' >&2
    exit 2
fi
mkdir -- "$1"
out=$(cd "$1" && pwd)
bash "$d/../shortcut/build.sh" "$out/bin"
cd "$out"
mkdir jobs
i=0
while read -r key cap profile scale; do
    i=$((i+1))
    bin/split "$key" white "$cap" "$profile" "$scale" 8 "jobs/$i.open" \
        > "jobs/$i.tsv" 2> "jobs/$i.csv"
done < "$d/targets.tsv"

{
    echo 'key,expanded,slots,certificates,open,seconds'
    for ((i=1;i<=97;++i)); do cat "jobs/$i.csv"; done
} > attempts.csv
for ((i=1;i<=97;++i)); do cat "jobs/$i.tsv"; done |
    awk -F'\t' '!seen[$1]++' > pieces.tsv
bin/check < pieces.tsv > pieces.sign
bin/bits < pieces.tsv | cmp - pieces.sign
awk -F'\t' '{
    key=$1
    while (length(key)>25) {
        key=substr(key,1,length(key)-(key~/[1-8]$/?4:5))
        print key
    }
}' pieces.tsv | sort -u > parents.txt
bin/combine parents.txt pieces.tsv > composed.tsv
awk -F'\t' '
    NR==1 {
        for (n=29;n<length($1);n+=8) wanted[substr($1,1,n)]=1
        next
    }
    !seen[$1]++ && (substr($1,1,length($1)-4) in wanted)
' "$d/open.txt" pieces.tsv composed.tsv > fresh.tsv
gzip -dc "$d/siblings.tsv.gz" | cmp - fresh.tsv
B6_BIN="$out/bin" bash "$d/verify.sh"

mkdir red
i=0
while read -r key cap profile scale; do
    i=$((i+1))
    bin/split "$key" black "$cap" "$profile" "$scale" 8 "red/$i.open" \
        > "red/$i.tsv" 2> "red/$i.csv"
done < "$d/refutations.tsv"
cat red/*.tsv > red-pieces.tsv
awk -F'\t' '{
    key=$1
    while (length(key)>133) {
        key=substr(key,1,length(key)-(key~/[1-8]$/?4:5))
        print key
    }
}' red-pieces.tsv | sort -u > red-parents.txt
bin/combine red-parents.txt red-pieces.tsv > red-composed.tsv
awk -F'\t' 'length($1)==133' red-pieces.tsv red-composed.tsv | sort > refuted.tsv
gzip -dc "$d/refuted.tsv.gz" | cmp - refuted.tsv
