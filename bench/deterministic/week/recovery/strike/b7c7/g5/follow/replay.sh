#!/usr/bin/env bash
# Linux. Arguments: native week utilities, White DAG build, new scratch directory.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3"
cd "$3"
base=xc2c4b8c6d1b3c6b4b3b4d7d5c4d5d8d5b4b7d5g2b7a8g2h2a8c8h2f2e1f2
h1=h7h5c8e8e7e6e8e6f7e6h1h5h8h5
h2=h7h5c8e8e7e6h1h5h8h5e8e6f7e6
h3=h7h5h1h5h8h5c8e8e7e6e8e6f7e6
n1=g8f6c8e8f6e8h1h7h8h7
n2=g8f6h1h7h8h7c8e8f6e8
H=$base$h1
F=$base$n1
children(){ echo "$1"|"$w/check" --positions|"$w/expand"|cut -f1|sort; }
force(){ children "$1"|cmp - <(echo "$1$2"); }
# Every unlisted child needs an actual finite win for the player now on move.
cutset(){
    local key=$1 count=$2 move
    shift 2
    children "$key" >legal
    [[ $(wc -l <legal) -eq $count ]]
    for move in "$@";do echo "$key$move";done|sort >missing
    comm -13 legal missing >invalid
    [[ ! -s invalid ]]
    comm -23 legal missing >>expected
    cat missing >>frontier
}
: >expected
: >frontier
cutset "$H" 19 a2a3 f2g2
force "${H}a2a3" f8a3
cutset "${H}a2a3f8a3" 3 b2a3
cutset "${H}a2a3f8a3b2a3" 24 h5h6 h5h7 h5h8 h5h3 a7a6 a7a5 c7c6 g7g6 g7g5 g8h6 g8e7
cutset "${H}a2a3f8a3b2a3h5h3" 2 f1h3
cutset "${H}f2g2" 29 h5h1 h5h2 h5h3 f8a3
cutset "${F}f2g2" 19 h7h1 h7h2 h7h3
cutset "${F}f2g3" 19 h7h2 h7h3 h7h4 g7g5
for king in g2 g3;do
    force "${F}f2${king}h7h2" "${king}h2"
done
cutset "${F}f2g2h7h2g2h2" 12 a7a6 a7a5 c7c6 e7e6 f7f6 f7f5 g7g6 g7g5 e8f6 e8d6

# One explicit Black policy under 11.Kg3. At each White node all legal
# children are covered by a certificate or carried to the next cut.
k=${F}f2g3
for pair in h7h4g3h4 g7g5h4g5 f8h6g5h6 e8g7h6g7 a7a5g7f7 c7c5f7e7;do
    force "$k${pair:0:4}" "${pair:4}"
    k=$k$pair
done
k=${k}c5c4
cutset "$k" 22 a2a3
k=${k}a2a3a5a4
cutset "$k" 20 b2b3 b2b4
: >rh4-open
for pawn in b2b3 b2b4;do
    m=$k${pawn}c4b3
    cutset "$m" 19 a1a2
    m=${m}a1a2b3a2
    cutset "$m" 18 c1b2 d2d4
    for x in c1b2 d2d4;do
        u=$m${x}a2b1b
        count=24
        if [[ $x == d2d4 ]];then count=21;fi
        cutset "$u" "$count" e2e4
        force "${u}e2e4" b1e4
        echo "${u}e2e4b1e4" >>rh4-open
    done
done
"$w/check" --positions <rh4-open >rh4-fens
[[ $(cut -f2 rh4-fens|sort -u|wc -l) == 2 ]]
zstd -qdc "$p/cuts.zst" >canonical
cut -f1 canonical|cmp - <(sort expected)
# Extend only the history portion. Recheck under each precise opening history.
{
    cat canonical
    for next in "$h2" "$h3";do
        sed -n "s/^$H/$base$next/p" canonical
    done
    { cat canonical;sed -n "s/^${F}f2g2h7h2g2h2/${F}f2g3h7h2g3h2/p" canonical; } |
        sed -n "s/^$F/$base$n2/p"
    sed -n "s/^${F}f2g2h7h2g2h2/${F}f2g3h7h2g3h2/p" canonical
} |sort >all
"$w/check" <all >checked
"$w/bits" <all|cmp - checked
cut -f1 all|cmp - <(cut -f1 checked)
awk 'NF!=3||seen[$1]++||$2!=1||$3<1{exit 1} END{if(NR!=630)exit 1}' checked
echo "JSON replay $(wc -l <canonical) canonical, $(wc -l <checked) total"

# Re-use the White strategy against 8...g5 ...Rh5 from the parent proof.
mkdir source
zstd -qdc <"$p/../proof.zst" >source/1.dag
printf '%sg7g5\t1\n' "$base"|cmp - "$p/../manifest"
a=${base}h7h5c8e8g7g5
b=${base}h7h5h1h5h8h5c8e8g7g5
force "${a}h1h5" h8h5
"$white/join" "${a}h1h5h8h5" /dev/null /dev/null transfer "$p/../manifest" source
mkdir wins
{ echo h1h5;cat transfer/1.dag; } >wins/1.dag
cp transfer/1.dag wins/2.dag
printf '%s\t1\n' "$a" "$b" >wins/manifest
"$white/verify" wins <wins/manifest >verified
"$white/verifybits" wins <wins/manifest|cmp - verified
awk '$2!=1||$3!=(NR==1?319623:319621){exit 1} END{if(NR!=2)exit 1}' verified
cat verified
