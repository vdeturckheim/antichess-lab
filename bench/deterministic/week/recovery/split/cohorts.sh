#!/usr/bin/env bash
# Recover the exact tested histories from the original frozen frontier files.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
d=${RECOVERY_DIR:-$p/..}/data
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
for i in deep27 full21 stalls14 scoop9 witness19;do
    gzip -dc "$d/$i/keys.gz" |cut -f1 |sort -u |cmp - "$p/data/$i.keys"
done
for i in scoopfollow stitched19;do
    gzip -dc "$d/$i/keys.gz" |cut -f1 |awk '{
        k=substr($1,1,length($1)-($1~/[1-8]$/?4:5))
        if(++n[k]==5)print k
    }'
done |sort -u >pool
"$b/check" --positions <pool |"$b/expand" |cut -f1 |sort >all
zstd -qdc "$d"/{scoop9/support,scoopfollow/trees,stitched19/trees,queen25/trees,queen8/trees,witness19/trees}.zst |
    cut -f1 |sort -u >old
awk '
    FILENAME==ARGV[1]{v[$1];next}
    {
        p=substr($1,1,length($1)-($1~/[1-8]$/?4:5))
        n[p]++;if($1 in v)s[p]++
    }
    END{for(p in n)if(n[p]>1 && !(p in v))print n[p]-s[p],p}
' old all >gaps
awk '$1==0{print $2}' gaps |sort |cmp - "$p/data/covered11.keys"
awk '$1==1||$1==2{print $2}' gaps |sort >candidate
"$b/check" --positions <candidate |"$b/expand" |cut -f1 |sort >legal
comm -23 legal old |cmp - "$p/data/missing13.keys"
echo "All seven history sets agree"
