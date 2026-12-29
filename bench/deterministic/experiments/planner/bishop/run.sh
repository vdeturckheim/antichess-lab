#!/usr/bin/env bash
# Three motivating Black-to-move positions and all earlier unmatched
# promotion histories. Use a fresh directory, with one process per key.
set -euo pipefail
export LC_ALL=C TARGET_COLOR=black DISCOUNT=13 BLACK_DEPTH=90
unset ORDER_MOVE REPACK POOL
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
exe=$(realpath "$2")
audit=$(realpath "$3")
mkdir -- "$4"
cd "$4"
case ${ID:-all} in
    A) r=0;;B)r=1;;C)r=2;;D)r=3;;all)r=-1;;*)exit 1;;
esac
q=$p/../promotions
"$b/frontier" "$q/transfer.roots" |awk 'length($1)==182{print $1}'|sort >all
awk 'FILENAME==ARGV[1]||FILENAME==ARGV[2]{a[$1];next}!($1 in a)' "$q/transfer.cpu" "$q/transfer.gpu" all >unmatched
awk 'FILENAME==ARGV[1]{a[$1];next}!($1 in a){print $1}' "$q/signs.tsv" "$q/keys" >>unmatched
[[ $(wc -l <unmatched) == 92 ]]
awk -v r=$r 'r<0 || (NR-1)%4==r' unmatched >keys
if ((r<0 || r==0));then gzip -dc "$p/probe.tsv.gz"|cut -f1 >>keys;fi
"$b/check" --positions <keys >positions
awk -F'\t' '$2!~/ b /{exit 1}{print $2 > (NR".fen")}' positions
echo 'worker,key,filter,budget,result,nodes,expanded,slots,generated,hits,search_s,local_s,pn,dn,excluded'
export exe cap=${CAP:-48000000}
for flag in ${ORDER:-0 1};do
    export BISHOP_FILTER=$flag
    [[ $flag == 0 || $flag == 1 ]]
    mkdir "$flag"
    seq "$(wc -l <keys)"|xargs -P"${WORKERS:-4}" -I% bash -ec '
        f=$BISHOP_FILTER/%
        "$exe" "$cap" 21 0 0 "$f.json" <%.fen >"$f.csv" 2>"$f.log"'
    i=0
    : >"$flag.tsv"
    while read -r key;do
        i=$((i+1))
        file=$flag/$i
        printf '%s,%s,%s,%s,' "${ID:-all}" "$key" "$flag" "$cap"
        cat "$file.csv"
        if [[ -s $file.json ]];then
            { printf '%s\t' "$key";cat "$file.json"; } >>"$flag.tsv"
        else grep -q '^unknown,\|^rejected,' "$file.csv";fi
    done <keys
    if [[ -s $flag.tsv ]];then
        "$b/check" <"$flag.tsv" >"$flag.signs"
        "$audit" <"$flag.tsv" |cmp - "$flag.signs"
    fi
done
touch COMPLETE
