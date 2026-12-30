#!/usr/bin/env bash
# Reconstruct obligations from the leaves without relying on repair's graph.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: audit.sh WEEK_BIN SIGNED_TREES OPEN_KEYS' >&2;exit 1; }
w=$(realpath "$1")
root=xc2c4b8c6d2d4
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
awk -v r="$root" '
    NF!=1 && NF!=3 {exit 1}
    NF==3 && ($2!=(length($1)%8==1?-1:1) || $3<1) {exit 1}
    index($1,r)!=1 || (length($1)-length(r))%4 || leaf[$1]++ {exit 1}
    {p=$1;while(length(p)>length(r)){
        p=substr(p,1,length(p)-4)
        internal[p]=1
    }}
    END{for(p in internal){if(leaf[p])exit 1;print p}}' "$2" "$3" |sort >"$t/internal"
"$w/check" --positions <"$t/internal" |"$w/expand" |cut -f1 >"$t/legal"
awk -v r="$root" '
    FILENAME==ARGV[1]{legal[$1]=1;options[substr($1,1,length($1)-4)]++;next}
    FILENAME==ARGV[2]{internal[$1]=1}
    $1!=r{if(!legal[$1])exit 1;count[substr($1,1,length($1)-4)]++}
    END{for(p in internal){
        # White must have all replies, Black selects one legal move.
        if(!options[p] || count[p]!=(length(p)%8==1?options[p]:1))exit 1
    }}' "$t/legal" "$t/internal" "$2" "$3"
