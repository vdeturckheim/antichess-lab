#!/usr/bin/env bash
# Every retained counter is a strategy, including on the other move orders.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
proofs=$(realpath "${2:-$d/proofs.tsv.gz}")
out=
if [[ -n "${3:-}" ]]; then out=$(realpath -m "$3"); fi
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
cd "$t"
check(){
    "$b/check" <"$1" >"$1.signs"
    "$b/bits" <"$1" | cmp - "$1.signs"
}
moves(){
    "$b/check" --positions | "$b/expand" |cut -f1 |sort
}
r=xc2c4b8c6b2b4c6b4d1c2b4a2c2h7h8h7a1a2h7h2h1h2f7f6a2a7a8a7g1f3a7a3b1a3b7b5c4b5c8a6b5a6d8a8
W=${r}f3g5a8g2f1g2f6g5
Y=${r}f3g5f6g5
A=${Y}h2h4a8g2f1g2g5h4
B=${Y}f2f4a8g2f1g2g5f4
C=g2c6d7c6 F=f2f4g5f4 R=h2h4g5h4 G=h2h6g7h6 N=h2h6g8h6
L=${W}${N}g2f1e7e6
I=${L}a3b1f8a3b1a3c7c5
J=${L}a3c2f8a3c2a3c7c5
gzip -dc "$proofs" >direct
check direct
cut -f3,4 "$d/jobs.tsv" |sort >expected
cut -f1,2 direct.signs |cmp - expected
[[ $(wc -l <direct.signs) == 205 ]]
# Negative leaf signs refer to White to move. Lift them into positive
# Black-to-move certificates by choosing the verified Black move.
awk '$2==-1{print substr($1,1,length($1)-4)}' direct.signs | sort -u >parents
[[ $(wc -l <parents) == 177 ]]
"$b/combine" parents direct >lift
check lift
awk '{print $1"\t1"}' parents >want
cut -f1,2 lift.signs |sort |cmp - want
# The proof format is history-relative. Only replace the outer key.
awk 'FNR==NR{if($2==1)pos[$1]=1;next} $1 in pos' direct.signs direct >positives
cat lift >>positives
for x in "$G" "$N"; do
    sed -n "s/^$W$x$F/$W$F$x/p" positives >>copied
done
sed -n "s/^$I/$J/p" positives >>copied
sed -n "s/^$W$R/$A/p; s/^$W$F/$B/p" positives >>copied
check copied
awk '$2!=1{exit 1} END{if(NR!=104)exit 1}' copied.signs
cat positives copied |cut -f1 |sort -u >known
[[ $(wc -l <known) == 309 ]]
gaps(){
    local k="$1" total="$2"
    shift 2
    moves <<<"$k" >legal
    [[ $(wc -l <legal) == "$total" ]]
    printf '%s\n' "$@" |sed "s/^/$k/" |sort |cmp - <(comm -23 legal known)
    echo "${k#$r} Black wins $((total-$#))/$total. Open UCI $*"
}
gaps "${r}f3g5f6g5" 22 a3b5 d2d3 d2d4 f2f3 f2f4 g2g3 g2g4 h2h4 h2h8
gaps "$W" 30 f2f4 g2c6 g2f1 h2h4 h2h6
gaps "$W$C" 22 a3b1 a3b5 a3c2 a6a7 e1d1 e1f1 e2e3 e2e4 f2f3 f2f4 h2h1 h2h3 h2h4 h2h6 h2h7
gaps "$W$R" 23 g2c6
gaps "$W$F" 29 g2c6 h2h6
gaps "$W$G" 23 f2f4 g2c6
gaps "$W$N" 23 f2f4 g2c6 g2f1
gaps "$L" 15 a3b1 a3c2
for knight in b1 c2; do
    gaps "${L}a3${knight}f8a3" 2 "${knight}a3"
done
for k in "$I" "$J"; do gaps "$k" 15 a3b1 a3c2; done
# Forced captures, including all choices whenever there are two.
only(){
    local k=$1
    shift
    printf '%s\n' "$@" |sed "s/^/$k/" |sort |cmp - <(moves <<<"$k")
}
equal(){
    local a bfen
    a=$("$b/check" --positions <<<"$1" |cut -f2)
    bfen=$("$b/check" --positions <<<"$2" |cut -f2)
    [[ -n "$a" && "$a" == "$bfen" ]]
}
equal "$I" "$J"
only "${r}f3g5" f6g5 a8a6 a8g2
only "${r}f3g5a8g2" f1g2 h2g2
only "${r}f3g5a8g2f1g2" f6g5
only "${Y}f2f4" a8a6 a8g2 g5f4
only "${Y}h2h4" a8a6 a8g2 g5h4
equal "$A" "$W$R"
equal "$B" "$W$F"
only "${Y}h2h4a8g2" f1g2
only "${Y}h2h4a8g2f1g2" g5h4
only "${Y}f2f4a8g2" f1g2 h2g2 f4g5
only "${Y}f2f4a8g2f1g2" g5f4
gaps "$A" 23 g2c6
gaps "$B" 29 g2c6 h2h6
only "${W}h2h4" g5h4
only "${W}${C}h2h4" g5h4
for x in "" "$R" "$F" "$G" "$N" "$G$F" "$F$G" "$N$F" "$F$N"; do
    only "${W}${x}g2c6" d7c6
    equal "$W$x$C" "$W$C$x"
done
for x in "" "$C" "$G" "$N" "$C$G" "$C$N"; do only "${W}${x}f2f4" g5f4; done
for x in "" "$C" "$F" "$C$F"; do only "${W}${x}h2h6" g7h6 g8h6; done
for x in "$G" "$N"; do
    equal "$W$x$F" "$W$F$x"
    gaps "$W$x$F" 22 g2c6
    gaps "$W$F$x" 22 g2c6
done
echo "205 original counters and 104 transports verified"
gzip -dc "$d/white-proofs.tsv.gz" >white
check white
printf '%s\t1\n' "${Y}f2f4g5f4" "${W}g2f1e7e5" "${W}g2f1e7e6" |sort >want
cut -f1,2 white.signs |cmp - want
awk '$4!=0{print $3"\t"$4}' "$d/white.tsv" |sort |cmp - want
moves <<<"$Y" >legal
comm -23 legal known |moves >replies
moves <<<"${W}g2f1" >>replies
cut -f3 "$d/white.tsv" |sort |cmp - <(sort replies)
echo "3 White proofs verified among 30 surveyed replies"
if [[ -n "$out" ]]; then
    (set -C; cat positives copied white |sort >"$out")
fi
