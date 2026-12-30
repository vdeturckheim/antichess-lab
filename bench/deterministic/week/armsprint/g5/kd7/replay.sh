#!/usr/bin/env bash
# Rebuild all legal promotion options and test each strategy under both histories.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
w=$(realpath "$1")
v=$(realpath "$2")
mkdir -- "$3"
cd "$3"
moves(){ "$w/check" --positions |"$w/expand" |cut -f1|sort; }
k=$(head -1 "$d/../rd8/sign"|cut -c1-117)e8d7
echo "$k"|moves|cmp - <(echo "${k}c6d7")
k=${k}c6d7
echo "$k"|moves >legal
[[ $(wc -l <legal) == 16 ]]
grep -v 'c8..$' legal >pawns
moves <pawns >promotions
for suffix in b k n q r;do sed "s/$/d7c8$suffix/" pawns;done|sort|cmp - promotions
[[ $(wc -l <promotions) == 45 ]]
zstd -dcq "$d/trees.zst" >first
sed 's/f2e3d6d2e3d2/f2e1d6d2e1d2/' first >second
cat first second |"$w/check" >signed
cat first second |"$w/bits" |cmp - signed
cmp signed "$d/signed"
cat first second |cut -f1|cmp - <(cut -f1 signed)
awk '$2!=1||seen[$1]++{exit 1}END{if(NR!=58)exit 1}' signed
cut -f1 first |grep 'd7c8.$' >loss
[[ $(wc -l <loss) == 26 ]]
comm -13 promotions loss|cmp - /dev/null
grep 'd7c8[qr]$' promotions|cmp - <(grep 'd7c8[qr]$' loss)
cut -f1 first|grep -v 'd7c8.$'|cmp - <(grep -E 'c8[bdh]8$' legal)
mkdir streams
g++ -std=c++23 -O3 -I"$week/../../.." "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
i=0
for file in "$d"/wins/*.zst;do
    s=${file##*/}
    key=$k${s%.zst}
    grep -Fxq "$key" promotions
    if grep -Fxq "$key" loss;then exit 1;fi
    zstd -dcq "$file" |./ranks decode white "$key" >stream 2>>sizes
    for root in "$key" "${key/f2e3d6d2e3d2/f2e1d6d2e1d2}";do
        ((++i))
        ln stream "streams/$i.dag"
        printf '%s\t1\n' "$root" >>manifest
    done
    rm stream
done
"$v/verify" streams <manifest >array &
pid=$!
"$v/verifybits" streams <manifest >bits
wait "$pid"
cmp array bits
cut -f1 manifest |cmp - <(cut -f1 array)
awk 'NF!=6||$2!=-1||seen[$1]++{exit 1}' array
cmp array "$d/wins.tsv"
awk -v p="$k" 'FILENAME==ARGV[1]{b[substr($1,length(p)+1,4)]++}
    FILENAME==ARGV[2] && index($1,p)==1{w[substr($1,length(p)+1,4)]++}
    FILENAME==ARGV[3]{m=substr($1,length(p)+1,4);print m,b[m]+0,w[m]+0,5-b[m]-w[m]}' loss array pawns
