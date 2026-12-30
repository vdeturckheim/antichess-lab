#!/usr/bin/env bash
# Score the same fixed set, and replay all recorded selectors legally.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
if [[ $# == 3 ]];then
    r=$(realpath "$3")
    for i in 0 1 2 3;do
        test -f "$r/$i/DONE"
        for j in 0 1;do
            f="$r/$i/run/$j"
            test ! -s "$f.proofs"
            echo "$i $j $(cat "$f.time")" >>times
            cat "$f.metrics" >>raw
            cat "$f.path" >>paths
        done
    done
    for file in raw paths;do tr ' ' '\t' <"$file"|sort >"$file.tsv";done
else
    cp "$d/"{raw.tsv,paths.tsv,times} .
fi
awk -F'\t' 'NR==FNR { root[$1,$2,$3,$5]=$15;next }
    {if(! (($1,$2,$3,$4) in root)||NF<5||NF>14)exit 1
     k=$1
     for(i=5;i<=NF;i++){split($i,f,"/");if(i==5 && root[$1,$2,$3,$4]!=f[1])exit 1;k=k f[1]}
     print k;delete root[$1,$2,$3,$4]}
     END{for(k in root)exit 1}' raw.tsv paths.tsv >lines
[[ $(wc -l <lines) == 48 ]]
sort -u lines | "$w/check" --positions >positions
# The earlier score and comparison code expects a fixed table layout.
# Feed it the preceding trial as the baseline instead of the 6.4M trial.
awk 'BEGIN{OFS="\t"} NR<=13 {print $1,$2,0,0,0,0,$6,0,0,$8}' "$d/../scores.tsv" >baseline
cmp <(tail -n+2 baseline|cut -f1) "$d/../roots"
sed s/38400000/96000000/g "$d/../score.awk" >score.awk
sed s/38400000/96000000/g "$d/../compare.awk" >compare.awk
:>empty
awk -f score.awk baseline "$d/../roots" empty /dev/null raw.tsv >scores.tsv
awk -f compare.awk scores.tsv >ranking.tsv
awk -v normalize=1 -f compare.awk scores.tsv >normalized.tsv
awk 'NF!=5||$1<0||$1>3||$2<0||$2>1||seen[$1,$2]++||$3<=0||$4<=0||$5<=0{exit 1}END{if(NR!=8)exit 1}' times
if [[ -f "$d/scores.tsv" ]];then
    cmp <(cut -f1-15 "$d/raw.tsv") <(cut -f1-15 raw.tsv)
    for f in paths scores ranking normalized;do cmp "$d/$f.tsv" "$f.tsv";done
fi
touch DONE
