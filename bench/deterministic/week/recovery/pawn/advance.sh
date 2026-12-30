#!/usr/bin/env bash
# Pick only open histories. At a White node every reply is required.
# Prioritize parents with few uncovered replies, with full legal generation.
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
dir=$(realpath "$2")
limit=$3
dest=$(realpath -m "$4")
[[ $limit =~ ^[1-9][0-9]*$ ]]
(cd "$dir";sha256sum --quiet -c COMPLETE)
mkdir "$dest"
cd "$dest"
sort -u >parents
[[ -s parents ]]
"$w/check" --positions <parents >pos
awk '$3!="w"{exit 1}' pos
"$w/expand" <pos |cut -f1 |sort -u >children
# Never remove a required reply from the denominator on draw risk.
"$w/join" --safe <children >safe
awk -v max="$limit" 'FILENAME==ARGV[1]{known[$1]=$2;next}
    FILENAME==ARGV[2]{safe[$1];next}
    {k=$1;p=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
        if(!(k in known))n[p]++
        if(known[k]==-1||!(k in safe))blocked[p]=1
        keys[k]=p
    }
    END{for(k in keys){
        p=keys[k]
        if(!known[p]&&!blocked[p]&&n[p]<=max&&!known[k])print k
    }}' "$dir/all.sign" safe children |sort -u >pivots
# Two plies of work under the selected Black choices. Unsafe paths
# do not receive work. The assembler must still account for them.
: >jobs
if [[ -s pivots ]];then
    "$w/check" --positions <pivots |"$w/expand" |cut -f1 |"$w/join" --safe >first
    if [[ -s first ]];then
        "$w/check" --positions <first |"$w/expand" |cut -f1 |"$w/join" --safe >second
        cat first second |sort -u >jobs
    fi
fi
wc -l parents children pivots jobs
