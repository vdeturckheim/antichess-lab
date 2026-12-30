#!/usr/bin/env bash
# Recheck published transfers on a machine with no private caches.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
: >all.keys
for i in {0..3};do
    q=$d/first/$i
    zstd -qdc "$q/evidence.zst"|"$w/check" >"$i.sign"
    zstd -qdc "$q/evidence.zst"|"$w/bits"|cmp - "$i.sign"
    zstd -qdc "$q/keys.zst" >"$i.keys"
    cut -f3-5 "$i.keys" |cmp - "$i.sign"
    awk 'FILENAME==ARGV[1]{if(FNR>1){t[$1]=$5;expected[$1]=1}next}
        NF!=6 || $2!~/^[IRP]$/ || $3!~/^xc2c4b8c6/ || $6!~/^(child|root|above|gap)$/ || !($1 in expected){exit 1}
        {t[$1]--}END{for(i in t)if(t[i])exit 1}' "$q/books.tsv" "$i.keys"
    cat "$i.keys" >>all.keys
done
awk '($3 in s)&&s[$3]!=$4{exit 1}
    {s[$3]=$4;src[$2]++;k[$6]++;if($6!="child")a[$3];n+=$5}
    END{print NR,length(s),src["R"],src["I"],src["P"],k["child"],k["gap"],k["above"],k["root"]+0,length(a),n}' all.keys
awk 'FNR>1{scans+=$2;nodes+=$3}END{printf "%.0f %.0f\n",scans,nodes}' "$d"/first/*/mining.tsv
awk 'FNR>1{g+=$2;t+=$5;r+=$7;i+=$10}END{print g,t,r,i}' "$d"/first/*/books.tsv
