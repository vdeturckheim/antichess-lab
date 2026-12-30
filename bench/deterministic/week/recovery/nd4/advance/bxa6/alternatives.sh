#!/usr/bin/env bash
# Count Black's legal alternatives and dual-replay White refutations.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: alternatives.sh WEEK_BIN NEW_DIR' >&2;exit 1; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2"
cd "$2"
root=xc2c4b8c6d2d4c6d4d1d4g7g5d4a7a8a7c1g5a7a2
a=${root}a1a2b7b5g5e7g8e7c4b5
b=${root}g5e7g8e7a1a2b7b5c4b5
old=${root}a1a2b7b5c4b5c8a6g5e7g8e7b5a6
check(){
    local name=$1 expected=$2 total=$3 ref=$4;shift 4
    zstd -qdc "$d/$name.zst" >rows
    for prefix in "$@";do
        printf '%s\n' "$prefix" |"$w/check" --positions |"$w/expand" |cut -f1|sort >legal
        [[ $(wc -l <legal) == "$total" ]]
        awk -v src="$ref" -v dest="$prefix" 'index($1,src)!=1{exit 1}
            {print dest substr($0,length(src)+1)}' rows >branch
        "$w/check" <branch >sign
        "$w/bits" <branch |cmp - sign
        awk '$2!=1{exit 1}{print $1}' sign |sort -u >done
        [[ $(wc -l <done) == "$expected" ]]
        comm -23 done legal |cmp - /dev/null
        comm -13 done legal >>missing
        cat sign >>both
        awk -v p="$prefix" '{nodes+=$3} END{print p,NR,nodes}' sign >>stats
    done
}
check eight 17 18 "$a" "$a" "$b"
check nine 16 20 "$old" "$old" "${a}c8a6b5a6" "${b}c8a6b5a6"
awk '{print substr($1,length($1)-3)}' missing |sort >left
printf '%s\n' c8a6 c8a6 d8a8 d8a8 d8a8 f7f6 f7f6 f7f6 f8h6 f8h6 f8h6 h8g8 h8g8 h8g8 |cmp - left
cat stats
