#!/usr/bin/env bash
# Enumerate every legal order of a fixed collection of moves by each side.
# Prefixes are regenerated from the initial board so compulsory captures,
# including choices unrelated to the planned exchange, are respected.
set -euo pipefail
export LC_ALL=C
bin=$(realpath "$1")
out=$(realpath -m "$2")
mkdir "$out"
cd "$out"
base=xc2c4b8c6b2b4c6b4d1c2b4a2
echo "$base" >step0
for ((ply=1;ply<=13;ply++));do
    "$bin/check" --positions <"step$((ply-1))" | "$bin/expand" |
        awk -v start="${#base}" -v turn="$((ply%2))" '
        BEGIN{
            list=turn ? "c2h7 a1a2 h1h2 a2a7 g1f3 b1a3 c4b5" : "h8h7 h7h2 a8a7 f7f6 a7a3 b7b5"
            n=split(list,m," ")
            for(i=1;i<=n;i++) legal[m[i]]=1
        }
        {
            move=substr($1,length($1)-3)
            if(!legal[move] || (length($1)-start)%4)next
            for(i=start+1;i<length($1)-3;i+=4) if(substr($1,i,4)==move)next
            print $1
        }' | sort >"step$ply"
done
"$bin/check" --positions <step13 >positions
cut -f2 positions |sort |uniq -c >counts
cat counts
