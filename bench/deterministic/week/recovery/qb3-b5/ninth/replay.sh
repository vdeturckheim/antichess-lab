#!/usr/bin/env bash
# Verify only the marked results. A missing witness has no game value.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
b=xc2c4b8c6d1b3b7b5b3b5
a=xc2c4b8c6d1a4b7b5a4b5
for r in 0 1 2 3;do
    mkdir "$r";cd "$r"
    sed -n "$((r+1))p" "$d/../keys" >key
    "$w/check" --positions <key |"$w/expand" |cut -f1|sort -u >moves
    "$w/check" --positions <moves |"$w/expand" |cut -f1|sort -u >responses
    for stage in start extra;do
        zstd -qdc "$d/$r/$stage.zst" >"$stage.raw"
        "$w/check" <"$stage.raw" >"$stage.tsv"
        "$w/bits" <"$stage.raw" |cmp - "$stage.tsv"
        cmp "$stage.tsv" "$d/$r/$stage.tsv"
    done
    cat start.raw extra.raw |sed "s/^$b/$a/" >other
    "$w/check" <other >other.tsv
    "$w/bits" <other|cmp - other.tsv
    sed "s/^$a/$b/" other.tsv|cmp - <(cat start.tsv extra.tsv)
    awk 'FILENAME==ARGV[1]{legal[$1]=1;next}
        !($1 in legal) || seen[$1]++ || NF!=3 || ($2!=1 && $2!=-1) {exit 1}
        FILENAME==ARGV[3] && $2!=1 {exit 1}' responses start.tsv extra.tsv
    awk 'FILENAME!=ARGV[3]{s[$1]=$2;next}
        {m=substr($1,62,4);n[m]++;b[m]+=s[$1]==1;w[m]+=s[$1]==-1}
        END{for(m in n)print m,n[m],b[m],w[m],n[m]-b[m]-w[m]}' \
        start.tsv extra.tsv responses |sort >coverage
    awk -v r="$r" 'NF!=5||$3==$2 || $5<0 {exit 1}
        {n+=$2;b+=$3;w+=$4;u+=$5;bad+=($4>0)}
        END{print r,NR,n,b,w,u,bad}' coverage |tee -a ../totals
    cd ..
done
cmp totals "$d/totals"
touch COMPLETE
