#!/usr/bin/env bash
# Validate both the signed histories and the effect on their parents.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
"$b/frontier" "$p/transfer.roots" |awk 'length($1)==182{print $1}' |sort >keys
awk '{k=substr($1,1,177);s=substr($1,182);if(seen[k,s]++||s!~/^[knqrb]$/)exit 1;a[k]++}
    END{if(NR!=750||length(a)!=150)exit 1}' keys
cut -c1-177 keys |sort -u >parents
gzip -dc "$p/transfer.tsv.gz" >proofs
"$b/check" <proofs >signed
awk '{if(seen[$1]++)exit 1;s+=$3}END{if(NR!=685||s!=13209)exit 1}' signed
cut -f1,2 signed |sort >both
sort -u "$p"/transfer.{cpu,gpu} |cmp - both
test -z "$(comm -23 <(cut -f1 both) keys)"
for engine in cpu gpu;do
    n=681
    if [[ $engine == gpu ]];then n=684;fi
    signs=$p/transfer.$engine
    sort -cu "$signs"
    [[ $(wc -l <"$signs") == "$n" ]]
    awk -F'\t' 'NR==FNR{a[$1];next}$1 in a' "$signs" proofs >subset
    "$b/combine" parents subset >composed
    "$b/check" <composed |cut -f1,2 |sort |cmp - "$p/direct.signs"
done
awk '$2!=1{exit 1}END{if(NR!=128)exit 1}' "$p/direct.signs"
for file in transfer direct;do
    awk -F, -v mode="$file" 'NR>1 {
        if($8+$9!=$7 || ($5!="cpu" && $5!="gpu") || $11<=0)exit 1
        if(mode=="direct" && $8!=0)exit 1
        n[$5]+=$7;w[$5]+=$9
    } END {
        if(mode=="direct"){if(NR!=17||n["cpu"]!=256||n["gpu"]!=256)exit 1}
        else if(NR!=33||n["cpu"]!=2724||n["gpu"]!=2736||w["cpu"]!=2208||w["gpu"]!=2208)exit 1
    }' "$p/$file.csv"
done
echo PASS
