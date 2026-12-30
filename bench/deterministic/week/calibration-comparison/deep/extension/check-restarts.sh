#!/usr/bin/env bash
# Verify restart origins, exact trial coverage, legal paths and determinism.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
if [[ $# == 3 ]];then
    for i in 0 1 2 3;do
        f=$3/$i
        test -f "$f/DONE"
        cat "$f/root" >>starts
        for j in 0 1;do
            test ! -s "$f/run/$j.proofs"
            echo "$i $j $(cat "$f/run/$j.time")" >>restarts.time
            cat "$f/run/$j.metrics" >>metrics
            cat "$f/run/$j.path" >>paths
        done
    done
    tr ' ' '\t' <metrics|sort >restarts.tsv
    tr ' ' '\t' <paths|sort >continuations.tsv
else
    cp "$d/"{starts,restarts.tsv,restarts.time,continuations.tsv} .
fi
i=0
for root in xc2c4b8c6 xc2c4c7c5 xc2c4c7c6 xc2c4g7g6;do
    ((++i))
    k=$(sed -n "${i}p" starts)
    expected=$k
    if ((i==3));then
        expected=${k%b5a6b8a6}
        test "$k" = "${expected}b5a6b8a6"
        a=$expected
        for m in b5a6 b8a6;do
            echo "$a"|"$w/check" --positions|"$w/expand"|cut -f1|cmp - <(echo "$a$m")
            a=$a$m
        done
    fi
    awk -v k="$root" -v want="$expected" -v n="$i" '$1==k{x=k;for(i=5;i<=NF;i++){split($i,a,"/");x=x a[1]}c[x]++}
        END{if(c[want]!=(n==4?2:4))exit 1;for(x in c)if(x!=want && c[x]>=c[want])exit 1}' "$d/paths.tsv"
done
:>empty
sed s/38400000/96000000/g "$d/../score.awk" >score.awk
awk -f score.awk /dev/null starts empty /dev/null restarts.tsv >policies.tsv
awk 'NR==FNR{if(NF!=16||$10||(!$9 && ($7<1||$8<1)))exit 1;seen[$1,$2,$3,$5]=$15;next}
    {if(NF<5||NF>14)exit 1;k=$1
    for(i=5;i<=NF;i++){split($i,f,"/");if(i==5 && f[1]!=seen[$1,$2,$3,$4])exit 1;k=k f[1]}
    print k;delete seen[$1,$2,$3,$4]}
    END{if(FNR!=16)exit 1;for(k in seen)exit 1}' restarts.tsv continuations.tsv |sort -u >lines
"$w/check" --positions <lines >positions
if [[ -f "$d/policies.tsv" ]];then
    cmp <(cut -f1-15 "$d/restarts.tsv") <(cut -f1-15 restarts.tsv)
    for f in starts policies.tsv continuations.tsv;do cmp "$d/$f" "$f";done
fi
touch DONE
