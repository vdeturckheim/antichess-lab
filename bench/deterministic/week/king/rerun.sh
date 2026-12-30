#!/usr/bin/env bash
# Rerun just the native DFPN jobs used in this evidence package.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
mkdir -- "$1"
out=$(cd "$1" && pwd)
bin=${KING_BIN:-$out/bin}
if [[ -z ${KING_BIN:-} ]]; then
    bash "$d/../shortcut/build.sh" "$bin"
fi
KING_BIN="$bin" bash "$d/verify.sh"
cd "$out"
mkdir jobs
tail -n +2 "$d/attempts.csv" |
while IFS=, read -r batch i key side cap profile scale depth rest; do
    path="jobs/$batch-$i"
    "$bin/split" "$key" "$side" "$cap" "$profile" "$scale" "$depth" "$path.open" \
        > "$path.tsv" 2> "$path.stats"
    cat "$path.stats" >> fresh.csv
done
awk -F'\t' 'FILENAME==ARGV[1]{want[$1]++;next} $1 in want' \
    "$d/black.sign" jobs/*.tsv |sort -u > black.tsv
# A response by White can be a complete certificate or a combination
# of several jobs. Promote each replayed win to its parent.
awk -F'\t' 'FILENAME==ARGV[1]{want[$1]++;next}
    {k=$1;while(length(k)>54) {
        k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
        print k
        if(k in want)break
    }}' "$d/white.sign" jobs/*.tsv |sort -u > parents.txt
cat jobs/*.tsv > pieces.tsv
"$bin/combine" parents.txt pieces.tsv |
    awk -F'\t' 'FILENAME==ARGV[1]{want[$1]++;next} $1 in want' "$d/white.sign" - |
    sort > white.tsv
for side in black white; do
    gzip -dc "$d/$side.tsv.gz" |cmp - "$side.tsv"
done
echo "Both certificate sets match byte for byte."
