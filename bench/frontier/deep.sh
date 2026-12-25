#!/usr/bin/env bash
set -euo pipefail
tag=$1 slots=$2 workers=$3 scale=$4 slack=$5 input=$6
out=build/frontier/$tag
mkdir -p "$out"
if [[ -f "$out/input.tsv" ]]; then cmp "$input" "$out/input.tsv"; else cp "$input" "$out/input.tsv";fi
echo "$slots $workers $scale $slack ${COMPACT:-build/frontier/compact} ${BLACK_DEPTH:-0} ${REPACK:-0} ${TARGET_COLOR:-both}" >"$out/new"
if [[ -f "$out/settings" ]];then cmp "$out/settings" "$out/new";fi
mv "$out/new" "$out/settings"
job() {
 local n=$1 id="$out/$1" fen
 [[ -e $id.csv ]] && return 0
 fen=$(sed -n "${n}p" "$input" |cut -f2)
 if [[ ${TARGET_COLOR:-} == mover ]];then
   case "$fen" in
     *" w "*) export TARGET_COLOR=white ;;
     *" b "*) export TARGET_COLOR=black ;;
   esac
 fi
 "${COMPACT:-build/frontier/compact}" "$slots" 21 "$scale" "$slack" "$id.json" <<<"$fen" >"$id.tmp" 2>"$id.children"
 if grep -Eq '^(win|loss),' "$id.tmp"; then
   build/replay "$fen" "$id.json" |cmp - <(cut -d, -f1,2 "$id.tmp")
 fi
 mv "$id.tmp" "$id.csv"
}
export out scale slack slots input
export -f job
seq "$(wc -l <"$input")" |xargs -n1 -P "$workers" bash -ec 'job "$1"' _
