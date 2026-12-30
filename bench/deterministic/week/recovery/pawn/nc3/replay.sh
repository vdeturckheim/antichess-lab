#!/usr/bin/env bash
# Combine only finite proofs covering all legal responses.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
source "$p/keys.sh"
dual() {
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
gzip -dc "$p/moves.gz" >moves
gzip -dc "$p/../nonh5.gz" >prior
dual moves
dual prior

# Replace the old 18.Rg1 continuation altogether. Retain the 33 other
# checked strategies. Two 19th-move roots have Black to move and sign -1.
awk -v k="$root" 'index($1,k)!=1' prior >input
[[ $(wc -l <input) == 33 && $(wc -l <moves) == 7 ]]
cat moves >>input
printf '%s\n' "$nc" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
awk -v k="$nc" '{
    n=length($1)-length(k)
    if(index($1,k)!=1 || (n!=4 && n!=8) || $2!=(n==4 ? 1 : -1))exit 1
    print substr($1,1,length(k)+4)
}' moves.sign |sort |cmp - legal

# No promotions precede the supplied roots. The new proof trees
# themselves include all mandatory replies and promotion choices.
awk -v b="$bh" '
index($1,b)!=1 || (length($1)-length(b))%4 {exit 1}
{ k=$1; while(length(k)>length(b)){k=substr(k,1,length(k)-4); print k} }
' input |sort -u >parents
"$w/combine" parents input >combined
dual combined
awk -v b="$bh" '$1==b' combined >bh3.tsv
dual bh3.tsv
awk -v b="$bh" '$1==b && $2==1 && $3==117744 {n++} END{exit n!=1}' bh3.tsv.sign
printf '%s  bh3.tsv\n' 3bda75d70cbcee97a1726c4f19425c6a27544b04db7562fbb7f4fc5b6476133d |sha256sum -c -
cat bh3.tsv.sign
