#!/usr/bin/env bash
# Rebuild the White strategy after 8...g5 using search and legal composition.
set -euo pipefail
export LC_ALL=C
unset D5_NO_SHARE BISHOP_FILTER
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
bash "$p/../../../alternatives/d5/build.sh" "$w/jobs" shared
a=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8d5a2a1a2g7g5

trial() {
    ./shared/split "$1" white "$2" "$3" "${5:-4}" "${6:-8}" "$4.gaps" >"$4.tsv"
    cat "$4.tsv" >>input
}
single() {
    [[ $(wc -l <"$1.gaps") == 1 ]] || return 1
    cat "$1.gaps"
}
trial "$a" 145000000 16 top
trial "$(single top)" 146000000 13 next
mapfile -t k <next.gaps
[[ ${#k[@]} == 4 ]]
trial "${k[1]}" 187000000 13 pawn
trial "${k[2]}" 187000000 13 bishop
[[ ! -s pawn.gaps && ! -s bishop.gaps ]]
# Two move orders differ only by an unusable en-passant square. Recheck the
# transported tree against the full fourth history along with every other row.
sed "s/^${k[1]}/${k[3]}/" pawn.tsv >>input
trial "${k[0]}" 172000000 16 rook
mapfile -t reply <rook.gaps
[[ ${#reply[@]} == 11 ]]
for j in 1 2 3 6 7 8 9; do
    trial "${reply[j-1]}" 113000000 13 "r$j"
done
trial "$(single r1)" 118000000 16 branch
for j in 4 5 10 11; do
    trial "${reply[j-1]}" 156000000 16 "r$j"
done
# Scale 10 makes shedding the larger army a stronger search preference.
trial "$(single r10)" 75000000 13 last 10 10
[[ ! -s last.gaps ]]
"$w/check" <input >input.sign
"$w/bits" <input |cmp - input.sign
awk -v a="$a" '
index($1,a)!=1 {exit 1}
{ k=$1; while(length(k)>length(a)){
    k=substr(k,1,length(k)-(k~/[1-8]$/?4:5)); print k
} if(k!=a)exit 1 }
' input |sort -u >parents
# Stream intermediate trees, retaining just the final certificate.
"$w/combine" parents input |awk -v a="$a" '$1==a' >white.tsv
"$w/check" <white.tsv >white.sign
"$w/bits" <white.tsv |cmp - white.sign
awk -v a="$a" '$1==a && $2==1 {print; n++} END{exit n!=1}' white.sign
gzip -dc "$p/../later/g5.gz" |cmp - white.tsv
