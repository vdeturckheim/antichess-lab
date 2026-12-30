#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$1
d=$2
:>traces
:>decisive
:>times
:>paths
for group in deep second; do
    for t in 0 1;do
        f=$group/$t
        cut -d' ' -f1-5 "$f.metrics"|cmp - "$f.in"
        cut -d' ' -f1,2,3,5 "$f.metrics"|cmp - <(cut -d' ' -f1-4 "$f.path")
        awk '$10==1{print $1}' "$f.metrics"|cmp - <(cut -f1 "$f.proofs")
        cat "$f.metrics" >>traces
        cat "$f.path" >>paths
        echo "$group $t $(cat "$f.time")" >>times
        if [[ -s $f.proofs ]]; then
            awk 'NR==FNR{if($10==1)part[++n]=$3;next}{print >("pass."part[FNR])}' "$f.metrics" "$f.proofs"
            for z in pass.*;do
                "$w/check" <"$z" >sign
                "$w/bits" <"$z" |cmp - sign
                cat "$z" >>decisive
                rm "$z"
            done
        fi
    done
done
sort -k1,1 -k3,3n -k5,5n traces |tr ' ' '\t' >raw.tsv
sort -k1,1 -k3,3n -k4,4n paths |tr ' ' '\t' >paths.tsv
awk -F'\t' '!($1 in proof)||length($0)<length(proof[$1]){proof[$1]=$0}
  END{for(k in proof)print proof[k]}' decisive|sort -k1,1 >proofs
:>checked.tsv
if [[ -s proofs ]];then
    "$w/check" <proofs >checked.tsv
    "$w/bits" <proofs|cmp - checked.tsv
    zstd -T1 -q -8 proofs -o proofs.zst
fi
awk -f "$d/score.awk" "$d/../matrix.tsv" roots follow checked.tsv raw.tsv >scores.tsv
