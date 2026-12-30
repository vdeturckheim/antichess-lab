#!/usr/bin/env bash
# Recheck every solver exit on CPU, then perform the counterfactual
# calculation with the recovered exits withheld.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
d=$p/data
(cd "$d" && sha256sum --quiet -c SHA256SUMS)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
check(){
    : >"$1.sign"
    if [[ -s $1 ]];then
        "$w/check" <"$1" >"$1.sign"
        "$w/bits" <"$1" |cmp - "$1.sign"
    fi
}
ancestors(){
    awk -v n="$2" '{p=$1;while(length(p)>n){
        p=substr(p,1,length(p)-(p~/[1-8]$/?4:5));print p}}' "$1" |sort -u
}
for run in hard sample shallow;do
    read -r jobs expanded root parts gaps rejected overflow nodes _ <"$d/$run/summary"
    [[ $root == 0 && $overflow == 0 ]]
    zstd -dcq "$d/$run/proved.zst" >"$run"
    zstd -dcq "$d/$run/gaps.zst" >"$run.gaps"
    check "$run"
    [[ $(wc -l <"$run.sign") == "$parts" && $(wc -l <"$run.gaps") == "$gaps" ]]
    [[ $(awk '{s+=$3}END{print s}' "$run.sign") == "$nodes" ]]
    awk -v n="$jobs" -v e="$expanded" -v f="$rejected" '
        NR>1{if($3||$5)exit 1;s+=$2;r+=$8}END{if(NR!=n+1||s!=e||r!=f)exit 1}' "$d/$run/run.tsv"
    tail -n +2 "$d/$run/run.tsv" |cut -f1 >"$run.keys"
    echo "$run $jobs incomplete roots, $parts recovered certificates, $nodes nodes"
done
cmp hard.keys "$d/hard/keys"
cmp sample.keys shallow.keys
cat "$p"/../bridge/match/*/keys.tsv |cut -f1|sort|cmp - sample.keys
for run in cut450 stalls14 gap491 deep27 queen8 queen25 witness19 scoop9 scoopfollow stitched19 remaining4 full21;do
    gzip -dc "$d/$run/keys.gz" >"$run.keys"
    "$w/check" --positions <"$run.keys" >/dev/null
    zstd -dcq "$d/$run/trees.zst" >"$run"
    check "$run"
    awk 'FILENAME==ARGV[1]{k[$1];next}!($1 in k){exit 1}' "$run.keys" "$run.sign"
done
cut -f1 hard hard.gaps|sort -u|cmp - cut450.keys
grep -F -f hard cut450 |sort|cmp - <(sort hard)
ancestors cut450.keys 13 >parents
awk 'FILENAME==ARGV[1]{k[$1];next}!($1 in k)' hard.sign cut450 >other
for run in other cut450;do
    "$w/combine" parents "$run" >"$run.assembled"
    check "$run.assembled"
done
[[ $(wc -l <other.assembled) == 257 && $(wc -l <cut450.assembled) == 283 ]]
comm -13 <(cut -f1 other.assembled.sign |sort) <(cut -f1 cut450.assembled.sign |sort) >gain
[[ $(wc -l <gain) == 26 ]]
k=xc2c4b8c6d1a4b7b5c4b5
grep -Fxq "$k" gain
printf '%s\t1\t2609\n' "$k" |cmp - <(grep "^$k[[:space:]]" cut450.assembled.sign)
echo "26 extra parents including 1.c4 Nc6 2.Qa4 b5 3.cxb5"
# Negative result on the 60 short cuts. No parent closed at the chosen roots.
awk 'NR>1&&$6>0&&$7<=20&&!$8{print $1}' "$d/shallow/run.tsv"|sort|cmp - "$d/shallow/selected"
for part in shallow shallow.gaps;do
    awk 'FILENAME==ARGV[1]{s[$1];next}{for(k in s)if(index($1,k)==1){print;break}}' "$d/shallow/selected" "$part" >"$part.pick"
done
cut -f1 shallow.gaps.pick|sort -u|cmp - gap491.keys
cat shallow.pick gap491 deep27 >mix
check mix
cut -f1 mix shallow.gaps.pick|sort -u >paths
ancestors paths 57 >parents
"$w/combine" parents mix >again
check again
[[ -z $(comm -12 "$d/shallow/selected" <(cut -f1 again.sign|sort)) ]]
# Recheck the four-machine mode and its continuation on independent histories.
zstd -dcq "$d/scoop9/support.zst" >kept
check kept
gzip -dc "$d/scoop9/frontier.gz" |cmp - scoopfollow.keys
grep -F -f kept scoopfollow |sort|cmp - <(sort kept)
ancestors scoopfollow.keys 29 >parents
"$w/combine" parents scoopfollow >assembled
check assembled
[[ $(wc -l <assembled) == 892 && $(wc -l <kept) == 36 ]]
echo "Four workers retained 36 certificates and assembled 892 ancestors"
b=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5c6b4b5d7
for piece in c8 d8 e8;do
    key=$b$piece'd7'
    echo "$key" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
    [[ $(wc -l <legal) == 19 ]]
    awk -v k="$key" 'index($1,k)==1&&$2==1{print $1}' witness19.sign queen8.sign|sort >closed
    test -z "$(comm -13 legal closed)"
    comm -23 legal closed |cut -c42- >open
    { echo b1a3; echo b1c3; if [[ $piece == c8 ]];then echo g2g4;fi; } |cmp - open
    echo "$piece to d7, $(wc -l <closed) of 19 replies covered"
done

gzip -dc "$d/rook.gz" >rook
check rook
cmp rook.sign "$d/rook.sign"
echo "${b%c6b4b5d7}" |"$w/check" --positions |"$w/expand" |cut -f1 |sort |cmp - full21.keys
awk '$2!=1{exit 1}END{if(NR!=7)exit 1}' full21.sign
[[ $(wc -l <full21.keys) == 21 && $(wc -l <stitched19.sign) == 1031 ]]
echo "7 of 21 Black replies after 4.Qxb5 have checked White wins"
for rank in A B C D;do
    cmp "$p/pilot/$rank/probes" "$p/pilot3/$rank/probes"
    cmp "$p/pilot/$rank/raw.gz" "$p/pilot3/$rank/raw.gz"
    cmp "$p/pilot/$rank/probes" "$p/pilot2/$rank/probes"
    cmp "$p/pilot/$rank/raw.gz" "$p/pilot2/$rank/raw.gz"
    gzip -dc "$p/pilot/$rank/raw.gz" >trial
    check trial
    awk 'FILENAME==ARGV[1]{r++;nodes+=$3;next}
        {total+=$7+$8;n+=$12;if($4>$3)exit 1}
        END{if(total!=r||nodes!=n)exit 1}' trial.sign "$p/pilot2/$rank/tally"
    awk '$4>$3{exit 1}' "$p/pilot3/$rank/tally"
    cut -f1-3,5,7-8,12 "$p/pilot/$rank/tally" |cmp - <(cut -f1-3,5,7-8,12 "$p/pilot3/$rank/tally")
done
for trial in pilot pilot2 pilot3;do
    awk '{a+=$2;b+=$3;c+=$4;d+=$7;e+=$8}END{
        if(NR!=9||d!=5||e!=273)exit 1;print "Gaps across nine jobs",a,b,c
    }' "$p"/"$trial"/*/tally
done
