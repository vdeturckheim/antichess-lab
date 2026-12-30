#!/usr/bin/env bash
set -euo pipefail
w=$1
base=$2
awk -v k="$base" 'index($1,k)!=1 || $2!=1 || length($1)<81 || (length($1)-73)%8!=0 || seen[$1]++ { exit 1 }
{for(i=77;i<length($1);i+=8) print substr($1,1,i)}' sign |sort -u >parents
"$w/check" --positions <parents |"$w/expand" |cut -f1 >edges
awk 'FILENAME==ARGV[1]{
    ok[$1]=1
    for(i=81;i<length($1);i+=8) nextmove[substr($1,1,i)]=substr($1,1,i+4)
    next
}
{
    p=substr($1,1,length($1)-4)
    n[p]++
    if($1 in ok) yes[p]++
    else if($1 in nextmove) deeper[p]++
    else print $1
}
END{for(p in n) print p,yes[p]+0,deeper[p]+0,n[p] >"coverage"}' sign edges |sort >missing
wc -l parents missing
