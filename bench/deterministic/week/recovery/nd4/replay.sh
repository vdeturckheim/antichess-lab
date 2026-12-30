#!/usr/bin/env bash
# Reproduce coverage and independently check all three lanes with no GPU.
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
p=$(cd "$(dirname "$0")" && pwd)
mkdir "$2"
cd "$2"
t=$PWD
check(){
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1" |cmp - "$1.signs"
}
stats(){
    awk -v mode="$1" -v rank="$r" 'FILENAME==ARGV[1]{
      if(seen[$1]++ || ($2!=1 && $2!=-1))exit 1
      a+=($2==1);b+=($2==-1);c+=$3;next
    }$2==mode{if($1!=rank || $3<=0 || $4!=a || $5!=b || $6!=c)exit 1
      print rank,mode,$3,a+b; ++n
    }END{if(n!=1)exit 1}' "$1.signs" "$d/times.tsv" >>"$t/bench"
}
for r in 0 1 2 3;do
    mkdir "$r";cd "$r"
    d=$p/data/$r
    bash "$p/keys.sh" "$w" "$r" |cmp - "$d/keys"
    sort "$d/keys" >legal
    cut -d, -f1 "$d/cpu.csv"|sort |cmp - legal
    cut -f1 "$d/gpu.scores"|sort |cmp - legal
    cut -f1 "$d/hybrid.scores"|sort |cmp - legal
    for mode in cpu gpu hybrid;do
        zstd -qdc "$d/$mode.zst" >"$mode"
        check "$mode"
        cut -f1 "$mode.signs"|sort >returned
        [[ ! -s returned || -z $(comm -23 returned legal) ]]
        stats "$mode"
    done
    # The intermediate checkpoints are subsets of the full hybrid
    # stream. Require identical history, sign and replayed tree size.
    for mode in first quarter;do
        awk 'FILENAME==ARGV[1]{s[$1];next}$1 in s' "$d/$mode.tsv" hybrid.signs >"$mode.signs"
        cmp "$mode.signs" "$d/$mode.tsv"
        stats "$mode"
    done
    awk 'FILENAME==ARGV[1]{a[$1];next}!($1 in a){print $2,$1}' first.signs "$d/hybrid.scores" |
        sort -k1,1n -k2,2 |cut -d' ' -f2 >todo
    head -n "$(( ($(wc -l <todo)+3)/4 ))" todo |cmp - "$d/top"
    cut -d, -f1 "$d/hybrid.csv"|sort |cmp - <(sort todo)
    cat "$d/top" <(cut -f1 first.signs)|sort >prefix
    cut -f1 quarter.signs|sort >returned
    test -z "$(comm -23 returned prefix)"
    cut -f1,2 cpu.signs gpu.signs |sort -u >union
    for mode in quarter hybrid;do cut -f1,2 "$mode.signs"|sort|cmp - union;done
    cat union >>../all
    awk -v i="$r" -v q="$(wc -l <"$d/top")" 'FILENAME==ARGV[1]{hit[$1];next}
         FILENAME==ARGV[2]{if(!($1 in hit) && ++n<=q)k[$1];next}
         FILENAME==ARGV[3]{if(++m<=q)r[$1];next}
         !($1 in hit){extra++;a+=($1 in k);b+=($1 in r)}
         END{print i,n,q,extra,a,b}' first.signs "$d/keys" todo union >>../ranking
    for set in live rollout;do
    while read -r time track wave tried hits promoted seconds;do
        key=$track.$wave
        raw="$d/$set/$key"
        [[ $(wc -l <"$raw.csv") == "$tried" ]]
        cut -d' ' -f3 "$raw.tsv" |cmp - <(cut -d, -f1 "$raw.csv")
        if ((hits+promoted));then
            zstd -dcq "$raw.zst" >"proofs.$set.$key"
            check "proofs.$set.$key"
            awk -v h="$hits" -v p="$promoted" '
              FILENAME==ARGV[1]{
                child[$3]; sub(/[a-h][1-8][a-h][1-8][nbrqk]?$/,"",$3)
                parent[$3];next
              }
              seen[$1]++{exit 1}
              FNR<=h && !($1 in child){exit 1}
              FNR>h && !($1 in parent){exit 1}
              END{if(FNR!=h+p)exit 1}' "$raw.tsv" "proofs.$set.$key.signs"
        fi
        echo "$tried $hits $promoted" >>"../$set"
    done <"$d/$set/progress"
    done
    sed -E 's/[a-h][1-8][a-h][1-8][nbrqk]?$//' legal |sort -u >parents
    "$w/combine" parents hybrid >lifted
    if [[ -s lifted ]];then check lifted;cat lifted.signs >>../parents.tsv;fi
    cd "$t"
done
test "$(wc -l <all)" == 121
awk '{n+=$1;h+=$2;p+=$3}END{if(n!=35||h!=4||p!=2)exit 1}' live
awk '{n+=$1;h+=$2;p+=$3}END{if(NR!=40||n!=316||h!=71||p!=43)exit 1}' rollout
cat */proofs.rollout.*.signs |awk '{s[$1];n+=$3} END{if(NR!=114||length(s)!=114||n!=2684509)exit 1}'
cat ranking
awk '{s[$2]+=$4;if($3>m[$2])m[$2]=$3}END{for(i in s)print i,s[i],m[i]}' bench|sort
if [[ -s parents.tsv ]];then cat parents.tsv;fi
