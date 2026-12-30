#!/usr/bin/env bash
# Reconstruct mandatory opening claims and bounded intermediate claims.
# A sign is an assertion to check. Only a complete strategy enters the book.
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
home=$(realpath "$2")
lane=$(realpath "$3")
[[ -f claims.tsv && -f boundary.tsv && -f intermediate.tsv ]]
[[ -s boundary.tsv || -s claims.tsv || -s intermediate.tsv ]] || exit 0
mkdir replay
: >replay/deferred.tsv
: >replay/import
: >replay/optional
cut -f1 boundary.tsv |sort -u >replay/keys
"$w/book" "$home/pool.db" probe <replay/keys >replay/cache
awk 'FILENAME==ARGV[1]{seen[$1];next}!($1 in seen)' replay/cache replay/keys >replay/other
if [[ -s replay/other ]];then
    "$w/check" --positions <replay/other >replay/prefixes
    "$w/harvest" "$lane" "$home/input.copy" replay/prefixes |
        awk -F'\t' 'FILENAME==ARGV[1]{requested[$1];next}$1 in requested' replay/other - >replay/import
fi
# Extra targets may use a snapshot sign that has no local witness. Avoid
# scanning the whole historical journal just to recover optional evidence.
# Bound the additional replay input to 16 MiB. Defer incomplete cuts as units.
if [[ -s intermediate.tsv ]];then
    cut -f3 intermediate.tsv |sort -u |
        awk 'FILENAME==ARGV[1]{seen[$1];next}!($1 in seen)' replay/keys - |
        "$w/book" "$home/pool.db" probe |
        awk 'bytes+length($0)+1<=16777216{bytes+=length($0)+1;print}' >replay/optional
fi
cat replay/cache replay/import replay/optional >replay/cut
: >replay/signs
if [[ -s replay/cut ]];then
    "$w/check" <replay/cut >replay/signs
    "$w/bits" <replay/cut |cmp - replay/signs
fi
awk -F'\t' '
    FILENAME==ARGV[1]{s[$1]=$2;next}
    FILENAME==ARGV[2]{
        if(NF!=2 || $2!~/^(-1|1)$/ || !($1 in s) || s[$1]!=$2)exit 1
        next
    }
    FILENAME==ARGV[3]{
        if(NF!=2 || $2!~/^(-1|1)$/ || ($1 in goal))exit 1
        required[$1]=1;goal[$1]=$2;next
    }
    {
        if(NF!=4 || $2!~/^(-1|1)$/ || $4!~/^(-1|1)$/ ||
           index($3,$1)!=1 || length($3)<=length($1) ||
           ($1 in required) || (($1 in goal) && goal[$1]!=$2))exit 1
        goal[$1]=$2
        if(!($3 in s))missing[$1]++
        else if(s[$3]!=$4)exit 1
    }
    END{
        for(k in goal){
            if(missing[k]) print k "\t" goal[k] "\t" missing[k] >"replay/deferred.tsv"
            else print k "\t" goal[k]
        }
    }' replay/signs boundary.tsv claims.tsv intermediate.tsv |sort >replay/wanted
# Missing required evidence always fails, even if optional targets exist.
if [[ -s boundary.tsv || -s claims.tsv ]];then
    [[ -s boundary.tsv && -s claims.tsv && -s replay/wanted ]]
fi
[[ -s replay/wanted ]] || exit 0
# Stop at the closest requested ancestor only when no outer target needs it.
# Use UCI promotion widths when stepping upward, including king promotion.
awk -F'\t' '
    FILENAME==ARGV[1]{goal[$1];next}
    {
        k=$1;limit=length(k)
        while(length(k)>1){
            k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
            if(k in goal)limit=length(k)
        }
        k=$1
        while(length(k)>limit){k=substr(k,1,length(k)-(k~/[1-8]$/?4:5));print k}
    }' replay/wanted replay/signs |sort -u >replay/parents
"$w/combine" replay/parents replay/cut |
    awk -F'\t' 'FILENAME==ARGV[1]{wanted[$1];next}($1 in wanted)||length($1)<=29' replay/wanted - >replay/top
cat replay/cut replay/top |awk -F'\t' '!seen[$1]++' >replay/all
"$w/check" <replay/all >replay/final
"$w/bits" <replay/all |cmp - replay/final
awk -F'\t' 'FILENAME==ARGV[1]{s[$1]=$2;next}
    !($1 in s)||s[$1]!=$2{exit 1}{print}' replay/final replay/wanted >replay/confirmed.tsv
"$w/book" "$home/pool.db" add <replay/all
zstd -q -1 -T1 -c replay/all >verified.tsv.zst
touch VERIFIED
