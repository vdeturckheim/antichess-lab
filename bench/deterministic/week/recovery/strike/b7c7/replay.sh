#!/usr/bin/env bash
# Re-evaluate 6.Qxc7 and the 8...g5 branch separately, preserving full histories.
set -euo pipefail
export LC_ALL=C
(($#==2)) || { echo "usage: replay.sh BIN NEW_DIR" >&2; exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
d=$p/../../forcing/qb3/deeper
w=$(realpath "$1")
mkdir -- "$2"
cd -- "$2"
(cd "$p"; sha256sum --strict --quiet -c SHA256SUMS)
bash "$d/replay.sh" "$w" prev
check(){
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1" |cmp - "$1.signs"
    awk -v n="$2" -v side="$3" -v nodes="$4" '
        NF!=3||seen[$1]++||$2!=side||$3<=0{exit 1}
        {total+=$3} END{if(NR!=n || total!=nodes)exit 1}' "$1.signs"
}
movegen(){ "$w/check" --positions |"$w/expand"|cut -f1|sort; }
root=xc2c4b8c6d1b3
r=$(tail -1 "$d/open.keys")
k=$(sed -n '4p' "$d/open.keys")
g=${k%????????????????????}
t=${k%????????}
n=${k}g8e7
b=${k}f8e7
zstd -qdc "$p/last-two.zst" >two
check two 2 1 102449
cut -f1 two |sort |cmp - "$d/white-open.keys"
cat prev/white two >fifteen
echo "${n}f1h3" |movegen >legal
cut -f1 fifteen |sort |cmp - legal
[[ $(wc -l <legal) == 15 ]]
zstd -qdc "$p/bishop.zst" >bishop
check bishop 16 1 128056
echo "${b}f1h3" |movegen >legal
cut -f1 bishop |sort |cmp - legal
printf '%s\n' "${n}f1h3" "${b}f1h3" "$b" "$n" "$k" >parents
cat fifteen bishop >all
"$w/combine" parents all >assembled
awk -v k="$k" '$1==k' assembled >k4
check k4 1 -1 420256
awk -v k="$k" 'length($1)==length(k)+4' assembled >children
check children 2 1 420255
echo "$k" |movegen >captures
cut -f1 children|sort|cmp - captures
echo "White wins after 11.Qxe7 against both captures. 420256 checked nodes."

# Conditional cut below 6.Qxc7. Validate full legal coverage through both
# move orders. The duplicate board remains an independent proof obligation.
zstd -qdc "$p/black.zst" >black
check black 57 1 17756
sort -cu "$p/open.keys"
"$w/check" --positions <"$p/open.keys" >positions
awk -F '\t' 'index($1,r)!=1 || $2 !~ / b / {exit 1}
    {fen[$2]++} END{if(NR!=4||length(fen)!=3)exit 1}' r="$r" positions
# The joiner deduplicates boards. Independently require exact edge
# coverage on both histories before checking its board-level report.
cat prev/trees black >proposal
{ head -n 4 "$d/open.keys"; cat "$p/open.keys"; } |sort >all.open
awk -v root="$root" '
    index($1,root)!=1||$1!~/^x([a-h][1-8][a-h][1-8])+$/ {exit 1}
    {k=$1;while(k!=root){a=substr(k,1,length(k)-4);print a,k;k=a}}
    END{if(NR!=8)exit 1}' all.open|sort -u >edges
cut -d' ' -f1 edges|sort -u|"$w/check" --positions >internal
"$w/expand" <internal >moves
awk '
    FILENAME=="internal"{side[$1]=$3;next}
    FILENAME=="edges"{n[$1]++;child[$2]=$1;next}
    {
        k=substr($1,1,length($1)-($1~/[1-8]$/?4:5))
        if(!(k in side)||seen[$1]++)exit 1
        if($1 in child){
            if(child[$1]!=k)exit 1
            delete child[$1]
        }else if(side[k]=="w")print $1
    }
    END{
        if(length(child)||length(side)!=length(n))exit 1
        for(k in side)if(side[k]=="b"&&n[k]!=1)exit 1
    }' internal edges moves|sort >needed
cut -f1 proposal|sort|cmp - needed
JOIN_SELECT=1 "$w/join" "$root" all.open proposal all.dag >all.gaps
"$w/check" --positions <all.open|cut -f2|sort -u >boards
[[ $(wc -l <boards) == 7 ]]
awk -F '\t' 'NF!=3||$2!="missing"{exit 1}{print $3}' all.gaps|sort|cmp - boards
echo "6.Qxc7 6...Qxh2 plan, 57 Black wins, four gaps on three boards."
echo "The older combined plan has seven unanswered histories and one now refuted at 11.Qxe7."
zstd -qdc "$p/eleven.zst" >eleven
l=$(sed -n 3p "$p/open.keys")
deep=${l}g7g5f4g5e8d7
check eleven 36 1 33270
echo "$l" |movegen >top
echo "$deep" |movegen >bottom
[[ $(wc -l <top) == 24 && $(wc -l <bottom) == 17 ]]
cat top bottom |sort >legal
{ cut -f1 eleven.signs
  printf '%s\n' "${l}g7g5" "${l}h7h3" "${deep}b1a3" "${deep}e1d1" "${deep}a2a4"
} |sort |cmp - legal
echo "11.f4 trap, 22/24 White wins. After ...g5 fxg5 Kd7, 14/17 Black wins."

# Reuse 13.Bxh3 through three different rook placements. The suffix after
# the exchange is identical, but repetition tests must use each prefix.
zstd -qdc "$p/ten.zst" >ten
check ten 34 1 863938
r8=${t}h7h8e8e7g8e7g1h3h8h3f1h3
awk -v k="$r8" 'index($1,k)==1' ten >fifteen-rook
[[ $(wc -l <fifteen-rook) == 15 ]]
echo "$r8"|movegen >legal
cut -f1 fifteen-rook|sort|cmp - legal
awk -v k="$r8" 'index($1,k)!=1' ten >extra
: >paths
for sq in h5 h6 h8;do
    a=${t}h7$sq
    e=${a}e8e7
    n=${e}g8e7
    r3=${n}g1h3${sq}h3f1h3
    sed "s/^$r8/$r3/" fifteen-rook >transposed
    check transposed 15 1 260671
    cat transposed >>extra
    printf '%s\n' "$r3" "${n}g1h3${sq}h3" "${n}g1h3" "$n" "$e" "$a" >>paths
done
echo "${t}h7h3" >>paths
cat k4 extra >moves-ten
"$w/combine" paths moves-ten >joined
awk -v k="$t" 'length($1)==length(k)+4' joined ten |sort >wins
check wins 20 1 1805555
echo "$t"|movegen >legal
[[ $(wc -l <legal) == 21 ]]
{ cut -f1 wins;printf '%s\n' "${t}h7h2"; } |sort|cmp - legal
echo "10.Qxe8, White beats 20/21 replies. Only 10...Rh2 remains open."
