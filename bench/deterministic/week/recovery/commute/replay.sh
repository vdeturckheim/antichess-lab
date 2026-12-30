#!/usr/bin/env bash
# Rebuild both histories for each line and reject missing legal siblings.
set -euo pipefail
export LC_ALL=C
if (($#<2||$#>3));then echo 'usage: replay.sh BIN NEW_DIR [EXTRA.tsv]' >&2;exit 1;fi
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
extra=/dev/null
if (($#==3));then extra=$(realpath "$3");test -s "$extra";fi
mkdir "$2"
cd "$2"
source "$d/plans.sh"
cmp leaders "$d/open.keys"
# Check every history from the usual initial position, including both
# alternatives 11.exd3 and 11.Bxf8 in the ...Bxd7 order.
"$w/check" --positions <plans >positions
awk -F'\t' 'NR<=3{i=1}NR>3{i=2+(NR-4)%5}i in fen&&fen[i]!=$2{exit 1}
{fen[i]=$2;unique[$2]}END{if(NR!=13||length(unique)!=6)exit 1}' positions
gzip -dc "$d/black.tsv.gz" >direct
dual(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
    awk -v winner="${2:-Black}" '$2!=1{exit 1}{n+=$3} END{print FILENAME,NR,winner,"wins with",n,"nodes"}' "$1.sign"
}
dual direct
# Each move up to these obligations has a four-character UCI encoding.
awk '{
  k=$1
  while(length(k)>61){
    child[k]=1
    k=substr(k,1,length(k)-4)
    parent[k]=1
  }
}
END{for(k in parent)print k >"ancestors"; for(k in child)print k >"paths"}' plans
sort ancestors >parents
"$w/check" --positions <parents >parent.fen
"$w/expand" <parent.fen >legal
awk 'FILENAME=="paths"{path[$1];next}
 FILENAME=="parent.fen"{side[$1]=$3;next}
 {k=substr($1,1,length($1)-4)
 if(! (k in side))exit 1
 if($1 in path){n[k]++;delete path[$1]}
 else if(side[k]=="w") print $1
 }
 END{if(length(path)) exit 1
 for(k in side)if(!n[k]||(side[k]=="b" && n[k]!=1))exit 1}' paths parent.fen legal |sort >want
# Transport JSON only as a candidate. Verify all duplicates in both checkers.
map(){
    awk -F'\t' -v a="$D" -v b="$Db" -v c="$P" -v d="$Dc" -v h="$H" -v j="$Hb" '{
        print
        if(index($1,a)==1)print b substr($1,length(a)+1) "\t" $2
        if(index($1,c)==1)print d substr($1,length(c)+1) "\t" $2
        if(index($1,h)==1)print j substr($1,length(h)+1) "\t" $2
    }' "$1"
}
map direct >all
cut -f1 all |sort |cmp - want
dual all
test "$(wc -l <all)" -eq 249
awk -v s="$esuffix" -v a="$H" -v b="$Hb" '
    $1==a s "e4e5" || $1==b s "e4e5"{if($3!=17104)exit 1; n++}
    END{if(n!=2)exit 1}' all.sign
# Revisit the selected sacrifices at two earlier Black decisions. White
# certificates are separate from any input to the Black proof assembler.
gzip -dc "$d/white.tsv.gz" >white
dual white White
map white >all.white
dual all.white White
awk '{n+=$3}END{if(NR!=48 || n!=11019)exit 1}' all.white.sign
for start in "$P" "$Pb" "$Dc";do
    for extra_moves in "" "${tail}h7h2h1h2";do
        root=$start$extra_moves
        echo "$root" |"$w/check" --positions|"$w/expand"|cut -f1 |sort >all.replies
        awk -v r="$root" 'length($1)==length(r)+4&&index($1,r)==1{print $1}' all.white.sign |sort >refuted
        expected=6
        if [[ -n $extra_moves ]];then expected=10;fi
        test "$(wc -l <all.replies)" -eq 19
        test "$(wc -l <refuted)" -eq "$expected"
        comm -13 all.replies refuted |cmp - /dev/null
        comm -23 all.replies refuted >>other.keys
    done
done
cp all leaves
if [[ -s $extra ]];then
    awk -F'\t' 'NR==FNR{listed[$1];next}NF!=2 || !($1 in listed){exit 1}' leaders "$extra"
    map "$extra" >more
    dual more
    cat more >>leaves
fi
comm -23 <(sort leaders) <(cut -f1 "$extra"|sort) >remaining
"$w/combine" parents leaves >formed
if [[ -s formed ]];then
    "$w/check" <formed >formed.sign
    "$w/bits" <formed |cmp - formed.sign
fi
awk 'NR==FNR{r[$1];next}$1 in r' starts formed >closed.tsv
if [[ -s closed.tsv ]];then dual closed.tsv;fi
echo "$(wc -l <remaining) boards left, $(wc -l <closed.tsv) verified eighth moves"
