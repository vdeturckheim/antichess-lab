#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo "usage: replay.sh WEEK_TOOLS WHITE_TOOLS NEW_DIRECTORY" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir "$3";cd "$3"
read -r _ k < <(sed -n 2p "$d/../../../thirteen")
base=${k}f1h3h4g4h3g4f8e7g4h5
: >verified
: >open
while read -r label suffix;do
    key=$base${suffix#-}
    mkdir "$label"
    printf '%s\n' "$key" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >"$label/children"
    i=0
    while read -r child;do
        i=$((i+1))
        file="$d/$label/$i.zst"
        if [[ -f $file ]];then
            zstd -qdc "$file" >"$label/$i.dag"
            printf '%s\t1\n' "$child"
        else
            printf '%s\t0\n' "$child"
            printf '%s\t%s\n' "$label" "$child" >>open
        fi
    done <"$label/children" >"$label/manifest"
    "$v/verify" "$label" <"$label/manifest" >"$label/sign"
    "$v/verifybits" "$label" <"$label/manifest" |cmp - "$label/sign"
    awk -v id="$label" 'NR==FNR{count+=$2;next}
        $2!=1{exit 1} {n++;print id "\t" $0}
        END{if(!n||n!=count)exit 1}' "$label/manifest" "$label/sign" >>verified
    echo "$label $(wc -l <"$label/sign")/$(wc -l <"$label/children")"
done <"$d/groups"
cmp verified "$d/verified"
cmp open "$d/open"
