#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
cd "$t"
moves(){ "$b/check" --positions |"$b/expand" |cut -f1 |sort; }
only(){
    local k="$1"
    shift
    printf '%s\n' "$@" |sed "s/^/$k/" |sort |cmp - <(moves <<<"$k")
}
check(){
    "$b/check" <"$1" >"$1.signs"
    "$b/bits" <"$1" |cmp - "$1.signs"
}
gaps(){
    local k="$1" total="$2"
    shift 2
    moves <<<"$k" >legal
    [[ $(wc -l <legal) == "$total" ]]
    printf '%s\n' "$@" |sed "s/^/$k/" |sort |cmp - <(comm -23 legal white)
    echo "$k $((total-$#))/$total White wins. Remaining $*"
}
v=xc2c4b8c6b2b4c6b4
a=${v}d1a4b4a2
u=${a}a4a7a8a7a1a2a7a2c1b2a2b2
m=${u}e2e3b2d2e1d2
l=${u}c4c5b2d2e1d2
p=${m}c7c6c4c5
q=${l}c7c6e2e3
only xc2c4b8c6b2b4 c6b4
only "${v}d1a4" b4a2
only "$a" a1a2 a4a2 a4a7 a4d7
only "${a}a4a7" a2c1 a8a7
only "${a}a4a7a8a7" a1a2
only "${a}a4a7a8a7a1a2" a7a2
only "${a}a4a7a8a7a1a2a7a2c1b2" a2b2
only "${u}e2e3" b2b1 b2d2
only "${u}c4c5" b2b1 b2d2
moves <<<"$u" >seventh
[[ $(wc -l <seventh) == 16 ]]
moves <seventh |grep 'b2b1$' >rook
[[ $(wc -l <rook) == 14 ]]
printf '%s\n' "${v}d1b3b4a2b3b7a2c1" "${a}a4d7a2c1" "${a}a4a7a2c1" >knight
cat knight rook |sort >all
cut -f1 "$d/sweep.tsv" |cmp - all
awk '{print $1,$2,($4>0?1:0)}' "$d/sweep.tsv" >status
awk '{print $1,$2,$4}' "$d/defense.tsv" |cmp - status
awk '$3==0{print $1}' status |sort >excluded
printf '%s\n' "${u}f2f3b2b1" "${v}d1b3b4a2b3b7a2c1" |sort |cmp - excluded
awk -v k="${u}f2f3b2b1" '$1!=k||$2!=3||$3<=0||$4!=0{exit 1}END{if(NR!=2)exit 1}' "$d/bound.tsv"
gzip -dc "$d/sweep.tsv.gz" >sweep
check sweep
awk '$4>0{print $1"\t1\t"$4}' "$d/sweep.tsv" |cmp - sweep.signs
gzip -dc "$d/dfpn.tsv.gz" >dfpn
check dfpn
awk '$4!=0{print $3"\t"$4}' "$d/trials.tsv" |sort >expected
cut -f1,2 dfpn.signs |cmp - expected

# Full board, side, EP and clock coincide. Replay the entire continuation
# independently from both move orders, including the Black counter.
printf '%s\n' "$p" "$q" |"$b/check" --positions |cut -f2 |sort -u >fen
[[ $(wc -l <fen) == 1 ]]
sed -n "s/^$p/$q/p" dfpn >transferred
check transferred
sed -n "s/^$p/$q/p" dfpn.signs |cmp - transferred.signs
[[ $(wc -l <transferred) == 23 ]]
cat dfpn.signs transferred.signs |awk '$2==1{print $1}' |sort >white
gaps "$m" 16 b7b5 c7c5 c7c6 g8h6
gaps "$l" 15 b7b5 b7b6 c7c6 d7d5 d7d6
cat dfpn transferred >trees
for k in "$p" "$q"; do
    gaps "$k" 17 d8a5 d8c7
    gaps "${k}d8a5f1a6" 4 a5c5
    gaps "${k}d8c7f1a6" 2 c7h2
    only "${k}d8a5f1a6a5c5" a6b7
    gaps "${k}d8a5f1a6a5c5a6b7" 2 c8b7
    gaps "${k}d8a5f1a6a5c5a6b7c8b7b1a3" 2 c5e3
    only "${k}d8c7f1a6c7h2h1h2b7a6h2h7" h8h7
    only "${k}d8c7f1a6c7h2" a6b7 h1h2
    only "${k}d8c7f1a6c7h2h1h2" b7a6
    echo "${k}d8c7f1a6c7h2a6b7" >>parents
done
"$b/combine" parents trees >counters
check counters
awk '{print $1"\t1"}' parents |sort >wins
cut -f1,2 counters.signs |cmp - wins
echo "Both 11.Bxb7 attempts after ...Qxh2 lose. Both histories still require the same two White wins."
