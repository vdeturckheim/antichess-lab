#!/usr/bin/env bash
# Reproduce all recorded non-timing columns. Output goes to a new directory.
set -euo pipefail
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
split=$(realpath "$1")
jobs=$(realpath "$2")
mkdir -- "$3"
out=$(cd "$3" && pwd)
while IFS=, read -r tag hist mode side slots profile scale height tail;do
    [[ $tag == trial ]] && continue
    key=${hist#xc2c4b8c6}
    [[ "$hist" != "$key" ]]
    "$here/trial.sh" "$out/$tag" "$split" "$jobs" "$key" "$mode" "$slots" "$profile" "$scale" "$height" "$side" |
        sed "s/^/$tag,/" |tee -a "$out/results.csv"
done < "$here/results.csv"
diff -u <(tail -n+2 "$here/results.csv"|cut -d, -f1-17) <(cut -d, -f1-17 "$out/results.csv")
"$here/merge.sh" "$jobs" "$out"
cat "$out"/medium/*.on.tsv "$out/branches" |sort -k1,1 |cmp - <(gzip -dc "$here/data/checked.tsv.gz")
