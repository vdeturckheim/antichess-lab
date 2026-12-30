#!/usr/bin/env bash
# Recheck each subsequent strategy and recompute the remaining replies.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3"
cd "$3"
bash "$d/../frontier.sh" "$w" base
zstd -qdc "$d/../extras.tar.zst" |tar -xf - {19..24}.dag
i=18
: >closed
for pack in "$d"/????;do
    [[ -d $pack ]] || continue
    move=${pack##*/}
    key=$(awk -v m="$move" 'substr($1,length($1)-3)==m{print}' base/remaining)
    [[ -n $key ]]
    printf '%s\t1\n' "$key" >manifest
    i=$((i+1))
    ln -f "$i.dag" 1.dag
    for v in verify verifybits;do
        "$white/$v" . <manifest >"$v.result"
        cmp "$pack/verify.tsv" "$v.result"
    done
    awk -v k="$key" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' verify.result
    echo "$key" >>closed
done
[[ $i == 24 ]]
comm -23 base/remaining <(sort closed) >open
wc -l closed open
