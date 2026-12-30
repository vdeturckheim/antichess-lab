#!/usr/bin/env bash
# With a third argument, collect independent runs in 0..3 and s0..s3.
# Otherwise audit the archived measurements without running a search.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 || $# == 3 ]] || exit 2
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
if [[ $# == 3 ]];then src=$(realpath "$3");fi
mkdir "$2";cd "$2"
if [[ $# == 3 ]];then
    for i in 0 1 2 3 s0 s1 s2 s3;do
        cat "$src/$i/raw" >>measure
        cat "$src/$i/paths" >>selector
        cat "$src/$i/times" >>times
        zstd -qdc "$src/$i/proofs.zst" >>proofs
    done
    tr ' ' '\t' <measure >raw.tsv
    tr ' ' '\t' <selector >paths.tsv
    zstd -q -9 -c proofs >proofs.zst
else
    cp "$d"/{raw.tsv,paths.tsv,times,proofs.zst} .
    zstd -qdc proofs.zst >proofs
fi
awk 'NF!=6||$1<0||$1>3||$2!~/^(deep|probe|follow)$/||$3!~/^[01]$/||$4<=0||$5<=0||$6<=0||seen[$1,$2,$3]++{exit 1}END{if(NR!=24)exit 1}' times
# Check every completed trial, including multiple streams from the same root.
cp raw.tsv raw
bash "$d/finish.sh" "$w" >replayed
awk '{if(($1 in v)&&v[$1]!=$2)exit 1;v[$1]=$2}' checked
sort -k1,1 -k3,3n checked |awk '!seen[$1]++' >shortest.tsv
printf '%s\n' xc2c4{a7a6,e7e6,g7g5,b7b5} >main
printf '%s\n' xc2c4b7b5c4b5{d7d6,e7e6,g7g6,c8a6} >follow
printf '%s\n' xc2c4b7b5 xe2e3b7b5 |"$w/check" --positions |"$w/expand" |cut -f1 >forced
printf '%s\n' xc2c4b7b5c4b5 xe2e3b7b5f1b5 |cmp - forced
"$w/check" --positions <forced |"$w/expand" |cut -f1 |sort >second
test "$(wc -l <second)" == 40
awk 'FILENAME==ARGV[1] {key=$1 SUBSEP $2 SUBSEP $3 SUBSEP $5; if(key in move)exit 1; move[key]=$15;next}
    {key=$1 SUBSEP $2 SUBSEP $3 SUBSEP $4
     if(!(key in move)||NF<4||NF>14)exit 1
     k=$1
     if(NF==4&&move[key]!="-")exit 1
     for(i=5;i<=NF;i++){split($i,m,"/");if(i==5&&move[key]!=m[1])exit 1;k=k m[1]}
     print k; delete move[key]}
    END{for(key in move)exit 1}' raw.tsv paths.tsv >lines
test "$(wc -l <lines)" == 192
sort -u lines |"$w/check" --positions >legal
# The same four follow-ups also have 6.4M entries, split by budget.
sed 's/38400000/96000000/g;s/32000000/6400000/g' "$d/../../score.awk" >score.awk
awk '$2==96000000 && length($1)==17' raw.tsv >deep
awk '!($2==96000000 && length($1)==17)' raw.tsv >rest
:>empty
awk -f score.awk "$d/../../../matrix.tsv" main second checked rest >scores.tsv
awk -f score.awk /dev/null follow empty checked deep >follow.tsv
# Compare lead choices and all non-timing columns when repeating a run.
if [[ -f $d/scores.tsv ]];then
    cmp <(cut -f1-15 "$d/raw.tsv") <(cut -f1-15 raw.tsv)
    for f in scores follow paths shortest;do cmp "$d/$f.tsv" "$f.tsv";done
fi
touch VERIFIED
head -5 scores.tsv
cat follow.tsv
