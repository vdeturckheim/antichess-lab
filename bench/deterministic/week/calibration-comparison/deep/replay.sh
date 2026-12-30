#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../../.." && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
cp "$d/roots" .
check_paths() {
    awk -F'\t' 'NR==FNR { root[$1,$2,$3,$5]=$15;next }
        {if(! (($1,$2,$3,$4) in root))exit 1
         k=$1
         for(i=5;i<=NF;i++){split($i,f,"/");if(i==5 && root[$1,$2,$3,$4]!=f[1])exit 1; k=k f[1]}
         print k;delete root[$1,$2,$3,$4]}
         END{for(k in root)exit 1}' raw.tsv paths.tsv |sort -u >lines
    "$w/check" --positions <lines >positions
}
if [[ ${3:-} == search ]];then
    awk -f "$d/patch.awk" "$d/../trace.cpp" >trace.cpp
    c++ -std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search" -I"$w/jobs" trace.cpp -o trace
    bash "$d/batch.sh" deep roots 38400000
    awk -f "$d/follow.awk" deep/0.path >follow
    cmp follow "$d/follow"
    bash "$d/batch.sh" second follow 32000000
    bash "$d/audit.sh" "$w" "$d"
    cmp <(cut -f1-15 "$d/raw.tsv") <(cut -f1-15 raw.tsv)
    cmp "$d/paths.tsv" paths.tsv
else
    cp "$d/"{raw.tsv,paths.tsv} .
    awk -f "$d/follow.awk" paths.tsv >follow
    cmp "$d/follow" follow
    :>checked.tsv
    if [[ -s $d/proofs.zst ]];then
        zstd -qdc "$d/proofs.zst" >proofs
        "$w/check" <proofs >checked.tsv
        "$w/bits" <proofs|cmp - checked.tsv
    fi
    awk -f "$d/score.awk" "$d/../matrix.tsv" roots follow checked.tsv raw.tsv >scores.tsv
fi
check_paths
cmp "$d/scores.tsv" scores.tsv
awk -f "$d/compare.awk" scores.tsv >ranking.tsv
awk -v normalize=1 -f "$d/compare.awk" scores.tsv >normalized.tsv
cmp "$d/ranking.tsv" ranking.tsv
cmp "$d/normalized.tsv" normalized.tsv
cat scores.tsv
# Test the ordinary capture and the en passant route independently.
printf '%s\n' xc2c4g7g6c4c5b7b{5,6} >pawn
"$w/check" --positions <pawn |"$w/expand"|cut -f1|sort >capture
sed 's/$/c5b6/' pawn|cmp - capture
sed 's/$/c7b6/' capture |"$w/check" --positions >recaptured
test "$(cut -f2 recaptured|sort -u|wc -l)" = 1
tail -1 recaptured|cut -f1|grep -Fxf follow
printf '%s\n' xc2c4c7c6b1c3b7b5c3b5c6b5c4b5a7a{5,6} >edge
"$w/check" --positions <edge |"$w/expand"|cut -f1|sort >edge.captures
sed 's/$/b5a6/' edge|cmp - edge.captures
"$w/check" --positions <edge.captures >edge.fen
test "$(cut -f2 edge.fen|sort -u|wc -l)" = 1
