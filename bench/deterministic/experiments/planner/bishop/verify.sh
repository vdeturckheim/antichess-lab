#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
audit=$(realpath "$2")
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
gzip -dc "$d/probe.tsv.gz" |"$b/check" >probes
test "$(wc -l <probes)" -eq 3
for arm in 0 1;do
    gzip -dc "$d/$arm.tsv.gz" >proofs
    "$b/check" <proofs |sort >signs
    "$audit" <proofs |sort |cmp - signs
    awk -F, -v a="$arm" '$3==a && $5=="win"{print $2 "\t1\t" $6}' "$d/paired.csv" |sort |cmp - signs
done
awk -F, '
    FILENAME==ARGV[1]{split($0,s,"\t");probe[s[1]]++;next}
    FNR>1{
        if ($4!=48000000 || $3!~/^[01]$/ || ++seen[$2,$3]!=1) exit 1
        k=(($2 in probe)?"probe":"held") " " $3
        count[k]++;expanded[k]+=$7;wins[k]+=($5=="win");keys[$2]++
    }
    END{
        if (length(keys)!=95 || length(count)!=4)exit 1
        for (i in keys)if(keys[i]!=2)exit 1
        for (i in count)printf "%s %d %d %.0f\n",i,count[i],wins[i],expanded[i]
    }' probes "$d/paired.csv" |sort
echo PASS
