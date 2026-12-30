#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || exit 2
mkdir "$2"
out=$(realpath "$2")
base=$(realpath "$1")
cd "$out"
: >wins
: >split.tsv
: >repairs.tsv
: >cuda.tsv
for line in queen2 queenking;do
    folder=$base/$line
    n=0
    while read -r k;do
        ((++n))
        f=$folder/$n
        awk -F, -v k="$k" 'NF!=6||$1!=k{exit 1}' "$f.log"
        paste <(tr ',' '\t' < "$f.log") <(tr ' ' '\t' <"$f.time") >>split.tsv
        if [[ ! -s "$f.open" ]];then
            cat "$f.trees" >>wins
            continue
        fi
        for wave in 1 2 3;do
            paste <(printf '%s\t%s\n' "$k" "$wave") <(cut -f2- "$f/$wave/report") <(tr ' ' '\t' <"$f/$wave.time") >>repairs.tsv
        done
        if [[ $line == queenking ]];then
            awk -v k="$k" 'NR>1{print k"\t"$0}' "$f/cuda/rounds.tsv" >>cuda.tsv
        fi
    done <"$folder/mine"
done
zstd -q -10 wins -o wins.zst
rm wins
