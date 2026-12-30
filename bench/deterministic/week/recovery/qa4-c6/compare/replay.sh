#!/usr/bin/env bash
# A shallow cut can contain a refutation at an earlier decision.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN JOIN_MATERIAL JOIN_LOG_SKIP
umask 077
[[ $# == 2 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$d/../../qa4-nc3/replay.sh" "$w" nc3
for f in candidates pool counter;do zstd -dcq "$d/$f.zst" >"$f";done
for f in pool counter;do
    "$w/check" <"$f" >"$f.tsv"
    "$w/bits" <"$f" |cmp - "$f.tsv"
done
cmp counter.tsv "$d/counter.tsv"
awk '$2!=1 || length($1)%8!=1 {exit 1}END{if(NR!=2)exit 1}' counter.tsv
# These are direct White wins. Require them to be present in the original pool.
grep -Fxf counter pool |cmp - counter
cat pool nc3/trees.tsv >combined
key=xc2c4b8c6d1a4d7d5a4c6b7c6c4d5d8d5g2g4c8g4b1c3
for variant in rejected guarded;do
    args=(JOIN_SELECT=1)
    if [[ $variant == guarded ]];then args+=(JOIN_COUNTER=1);fi
    env "${args[@]}" "$w/join" "$key" candidates combined "$variant.dir" nc3/manifest nc3 >"$variant"
    cmp "$variant" "$d/$variant"
    awk 'FILENAME==ARGV[1]{bad[$1]=1;next}
        {for(k in bad)if(index($1,k)==1)print k}' counter.tsv "$variant" |sort -u >"$variant.conflicts"
    echo "$variant $(wc -l <"$variant") $(wc -l <"$variant.conflicts")"
done
cut -f1 counter.tsv |sort |cmp - rejected.conflicts
test ! -s guarded.conflicts
test "$(wc -l <rejected)" == 3 && test "$(wc -l <guarded)" == 27
touch COMPLETE
