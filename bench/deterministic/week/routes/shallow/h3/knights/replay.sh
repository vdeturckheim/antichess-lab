#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir -- "$3"
cd "$3"
printf "%s\n" "h6g4 win" "h6f5 win" |cmp - "$d/attempts"
root=xc2c4b7b5c4b5d7d6d1a4b8c6b5c6g8h6a4a7a8a7h2h3
first=${root}c8h3h1h3a7a2a1a2d8a8a2a8
other=${root}a7a2a1a2c8h3h1h3d8a8a2a8
for k in "$first" "$other";do
    echo "$k"|"$w/check" --positions |"$w/expand"|cut -f1 |sort >legal
    [[ $(wc -l <legal) == 13 ]]
    while read -r m verdict;do
        [[ $m =~ ^h6(g4|g8|f5)$ && $verdict == win ]]
        grep -Fxq "$k$m" legal
        printf '%s\t1\n' "$k$m">manifest
        zstd -qdc "$d/data/$m.zst" >1.dag
        "$v/verify" . <manifest >mail
        "$v/verifybits" . <manifest |cmp - mail
        sed "s/^$first/$k/" "$d/data/$m.sign" |cmp - mail
        awk -v key="$k$m" '$1!=key || $2!=1 || NF!=6{exit 1}END{if(NR!=1)exit 1}' mail
        cat mail
    done <"$d/attempts"
done
