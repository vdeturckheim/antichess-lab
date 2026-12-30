#!/usr/bin/env bash
# Regenerate the exact selected sibling and counterexample proofs.
set -euo pipefail
export LC_ALL=C WDL_PIECES=0
[[ $# == 2 ]] || { echo 'usage: regenerate.sh SPLIT NEW_DIRECTORY' >&2;exit 1; }
split=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2"; cd "$2"
while read -r id key side slots profile scale depth _;do
  case "$id" in
    cold_10|cold_12|cold_13|cold_19|cold_2|cold_27|cold_28|cold_29|cold_32|cold_33|cold_35|cold_40|cold_7|cold_8) ;;
    br2_11|deep_1|deep_2|deep_3|ext2_1) ;;
    *) continue ;;
  esac
  "$split" "$key" "$side" "$slots" "$profile" "$scale" "$depth" "$id.gaps" >"$id.tsv" 2>"$id.log"
done <"$d/split.tsv"
cat cold_*.tsv |awk 'length($1)==17 || length($1)==25' |sort >white
awk 'FILENAME==ARGV[1]{want[substr($1,1,33)]=1;next}
     length($1)==37 && substr($1,1,33) in want && !seen[$1]++' "$d/candidates" \
     deep_{1,2,3}.tsv ext2_1.tsv br2_11.tsv |sort >black
for side in white black;do cmp "$side" <(zstd -qdc "$d/$side.zst");done
echo 'All 68 proof rows regenerated.'
