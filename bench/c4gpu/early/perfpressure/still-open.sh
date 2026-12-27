#!/usr/bin/env bash
# Check batch applicability without modifying the live journal. The resulting
# list is advisory and expires when the worker updates its frontier.
set -euo pipefail
export LC_ALL=C
src=$(realpath "${1:?worker}")
batch=$(realpath "${2:?private closure output}")
out=$(realpath -m "${3:?fresh private directory}")
[[ $out != "$src" && $out != "$src"/* && ! -e $out && -f $batch/complete ]] || exit 2
mkdir "$out"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
capture(){
    stat -c '%i %s %y' "$src/latest.tsv" >"$tmp/before" || return 1
    cp "$src/latest.tsv" "$tmp/status" || return 1
    stat -c '%i %s %y' "$src/latest.tsv" >"$tmp/after" || return 1
    cmp -s "$tmp/before" "$tmp/after"
}
capture || { sleep 2;capture; } || exit 75
gzip -dc "$batch/delta.tsv.gz" >"$tmp/delta"
if [[ -f $batch/missing/complete ]];then
    gzip -dc "$batch/missing/delta.tsv.gz" >>"$tmp/delta"
fi
awk -F'\t' '
  FILENAME==ARGV[1]{
    if($1 in want)exit 2
    want[$1]=$3
    sign[$1]=$2
    type[$1]=$4
    next
  }
  ($1 in want)&&want[$1]==$7{
    if($2!=0&&$2!=sign[$1])exit 2
    if(!$2)print $1"\t"type[$1]
  }' "$tmp/delta" "$tmp/status" >"$out/paths.tsv"
awk -F'\t' '{n[$2]++}END{print "direct,joins";print n["direct"]+0","n["join"]+0}' "$out/paths.tsv" | tee "$out/counts.csv"
sha256sum <"$tmp/status" >"$out/status.sha256"
