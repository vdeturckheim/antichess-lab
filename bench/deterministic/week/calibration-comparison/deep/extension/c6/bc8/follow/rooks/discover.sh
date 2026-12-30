#!/usr/bin/env bash
# Regenerate every measured finite search. No tables or prior search required.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: discover.sh SPLIT WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C WDL_PIECES=0
unset D5_NO_SHARE
here=$(cd "$(dirname "$0")" && pwd)
split=$(realpath "$1")
week=$(realpath "$2")
mkdir "$3";cd "$3"
mapfile -t keys <"$here/../rh4/rooks"
: >proofs
while read -r tag i s n scale expanded used reuse won left seconds rss kind;do
    [[ $tag != tag ]] || continue
    [[ $tag =~ ^[a-z0-9.-]+$ && $i =~ ^[1-4]$ ]]
    key=${keys[i-1]}$s
    "$split" "$key" black "$n" 14 "$scale" 1 "$tag.gaps" >"$tag.tree" 2>"$tag.log"
    awk -v e="$expanded" -v u="$used" -v r="$reuse" -v w="$won" -v l="$left" '
      BEGIN{FS="[,\t]"} NR==1 && $4!=r{exit 1}
      NR==2 && ($2!=e||$3!=u||$4!=w||$5!=l){exit 1}
      END{if(NR!=2)exit 1}' "$tag.log"
    case $kind in
        black|white) cat "$tag.tree" >>proofs ;;
        screen) ;;
        control)
            for t in check bits;do
                "$week/$t" <"$tag.tree" >"$tag.$t"
                awk -v k="$key" '$1!=k || $2!=1 || $3!=550391 {exit 1} END{if(NR!=1)exit 1}' "$tag.$t"
            done ;;
        *) exit 1 ;;
    esac
done <"$here/search.tsv"
zstd -dc "$here/proofs.zst" |cmp - proofs
echo 'Reproduced all recorded searches and the original direct transposition control.'
