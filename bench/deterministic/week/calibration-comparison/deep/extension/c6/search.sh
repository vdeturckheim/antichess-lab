#!/usr/bin/env bash
# Reproduce the cold screens sequentially in the order recorded.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo "usage: search.sh WEEK_BIN NEW_DIRECTORY" >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
week=${WEEK_DIR:-$(cd "$here/../../../.."&&pwd)}
bin=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$week/alternatives/d5/build.sh" "$bin/jobs" search
while read -r group row key side budget profile height rest;do
    [[ $group != group ]]||continue
    x=$group.$row
    WDL_PIECES=0 /usr/bin/time -f "%e\t%M" -o "$x.time" \
      ./search/split "$key" "$side" "$budget" "$profile" 4 "$height" "$x.gaps" >"$x.tsv" 2>"$x.log"
    awk -F'[\t,]' -v k="$key" -v tag="$x" '
      $1!=k{exit 1} NR==1{p=$2;d=$3;r=$4;next}
      NR==2{print tag "\t" p "\t" d "\t" r "\t" $2 "\t" $3 "\t" $4 "\t" $5}
      END{if(NR!=2)exit 1}' "$x.log" >>rerun
    if [[ ! -s $x.gaps ]];then cat "$x.tsv" >>trees;fi
done <"$here/search.tsv"
awk 'BEGIN{OFS="\t"} NR>1{print $1 "." $2,$8,$9,$10,$11,$12,$13,$14}' "$here/search.tsv" >expected
cmp expected rerun
zstd -dc "$here/wins.zst"|cmp - trees
