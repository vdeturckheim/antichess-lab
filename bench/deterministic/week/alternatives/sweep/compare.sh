#!/usr/bin/env bash
# Reconstruct the untouched input and prove every reported parent without
# access to saved CPU strategies, tables, database or GPU.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$p/build.sh" "$PWD/fold"
bin=$PWD/fold
printf 'worker\twave\tarm\thistories\tverified\trequested\tparents\trequested_parents\tcovered\troot\tservice_ms\twall_us\n' >results.tsv
both(){
    if [[ -s $1 ]];then
        "$w/check" <"$1" >"$1.signs"
        "$w/bits" <"$1" |cmp - "$1.signs"
    else : >"$1.signs";fi
}
measure(){
    local arm=$1 keys=$2 proofs=$3 timing=$4 count us ms metrics
    both "$proofs"
    awk 'FILENAME==ARGV[1]{if(seen[$1]++)exit 1;next}
         !($1 in seen)||once[$1]++{exit 1}' "$keys" "$proofs.signs"
    metrics=$("$bin" "$k" "$side" gaps "$arm.parents" <"$proofs")
    both "$arm.parents"
    count=$(wc -l <"$keys")
    ms=$(awk -v a="$arm" 'NR>1&&(a!="first"||NR==2){n+=$10}END{printf "%.4f",n}' "$timing/rounds.tsv")
    if [[ $arm == first ]];then
        # This measurement stops before the external replay, unlike COMPLETE.
        us=NA
    else
        us=$(awk -v n="$count" -v v="$(wc -l <"$proofs.signs")" '
              NR==2{if($1!=n || $3!=v) exit 1;print $5} END{if(NR!=2)exit 1}' "$timing/COMPLETE")
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$rank" "$wave" "$arm" "$count" "$metrics" "$ms" "$us"
}
for rank in 0 1 2 3;do
    for wave in 44 46;do
        (
            d=$p/data/$rank/$wave
            a=$p/../rotation/data/$rank/$wave
            mkdir "$rank.$wave";cd "$rank.$wave"
            read -r k side _ <"$d/report"
            [[ $side == black ]]
            for f in gaps variants trace.tsv proofs.tsv;do
                zstd -qdc "$d/$f.zst" >"$f"
            done
            awk '{print FNR*(FILENAME==ARGV[1]?1:3),$1}' gaps variants |
                sort -k1,1n -k2,2 |awk '!seen[$2]++{print $2}' >all
            gzip -dc "$a/all.gz" |cmp - all
            "$w/check" --positions <all >positions
            awk -v k="$k" 'index($1,k)!=1{exit 1}' positions
            for arm in old new;do
                gzip -dc "$a/$arm/keys.gz" >"$arm.keys"
                gzip -dc "$a/$arm/proofs.gz" >"$arm.tsv"
                measure "$arm" "$arm.keys" "$arm.tsv" "$a/$arm"
            done
            awk '$6==96000{print $1}' trace.tsv|sort >traced
            sort all|cmp - traced
            awk 'FILENAME==ARGV[1]{if($5&&$6==96000)yes[$1]=1;next}
                 $1 in yes' trace.tsv proofs.tsv >first.tsv
            measure first all first.tsv "$d"
            measure wide all proofs.tsv "$d"
            awk '$5!=0{print $1,$5}' trace.tsv|sort >expected
            awk '{print $1,$2}' proofs.tsv.signs|sort|cmp - expected
        ) >>results.tsv
    done
done
awk 'NR>1{a=$3;n[a]+=$4;v[a]+=$5;t[a]+=$6;c[a]+=$7;b[a]+=$8;g[a]+=$9;r[a]+=$10;m[a]+=$11;w[a]+=$12}
     END{for(a in n)print a,n[a],v[a],t[a],c[a],b[a],g[a],r[a],m[a],(a=="first"?"NA":w[a])}' results.tsv|sort
