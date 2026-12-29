#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
audit=$(realpath "$2")
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
k=xc2c4b7b5c4b5d7d6d1c2c8b7c2h7h8h7f2f3h7h2h1h2b7f3e2f3b8c6b5c6d8c8f1a6c8a6h2h6g8h6b2b3a6a2a1a2a8d8a2a7
gzip -dc "$d/fresh.tsv.gz" >book
"$b/check" <book >signs
"$audit" <book |cmp - signs
awk -v k="$k" '
    {if(++seen[$1]!=1 || index($1,substr(k,1,85))!=1)exit 1
     n+=$3;rd+=index($1,substr(k,1,97))==1}
    END{if(NR!=11147 || n!=436719 || rd!=11008)exit 1}' signs
echo "$k" >root
awk -v k="$k" 'index($1,k)==1 && length($1)==105{
    if($2!=1)exit 1
    print substr($1,102)
}' signs |sort |cmp - <(printf 'd8b8\nd8c8\nd8d7\ne8d7\n')
"$b/frontier" root book >routes
awk -v k="$k" '
    {if ($2!=k || $5!=1 || $1!=$3"a7c7" || ++seen[$3]!=1)exit 1
     move=substr($3,102)
     if ($4!=(move=="d8a8" || move=="h6g4"))exit 1}
    END{if(NR!=11)exit 1}' routes
printf '%s\n' "${k}d8a8a7c7h6g4f3g4" "${k}h6g4a7c7d8a8f3g4" >both
"$b/check" --positions <both >positions
[[ $(cut -f2 positions |sort -u |wc -l) == 1 ]]
cut -f2 positions |head -1
echo PASS
