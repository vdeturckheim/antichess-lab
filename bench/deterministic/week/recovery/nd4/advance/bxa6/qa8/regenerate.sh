#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: regenerate.sh SPLIT NEW_OUTPUT' >&2;exit 1; }
s=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2"
cd "$2"
export WDL_PIECES=0 LC_ALL=C
while read -r id key side slots profile scale depth _;do
  case "$id" in
    os_4|os_5|s15_6|s15_7|s15_8|bff_2|s17_2|ssr_17|ssr_20|ssp_17|ssp_20|ssp_21) ;;
    *) continue ;;
  esac
  "$s" "$key" "$side" "$slots" "$profile" "$scale" "$depth" "$id.gaps" >"$id.tsv" 2>"$id.log"
done <"$d/split.tsv"
cat os_{4,5}.tsv s15_{6,7,8}.tsv |cmp - <(zstd -qdc "$d/white.zst")
cmp bff_2.tsv <(zstd -qdc "$d/black.zst")
cat s17_2.tsv ssr_{17,20}.tsv ssp_{17,20,21}.tsv |cmp - <(zstd -qdc "$d/more.zst")
