#!/usr/bin/env bash
# Exact-history verification of the alternate cut. A missing edge has no verdict.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
(($#==2)) || { echo "usage: replay.sh BIN NEW_DIR" >&2; exit 2; }
bin=$(realpath "$1")
mkdir -- "$2"
cd -- "$2"
(cd "$p"; sha256sum --strict --quiet -c SHA256SUMS)
bash "$p/../replay.sh" "$bin"
root=xc2c4b8c6d1b3
pivot=${root}c6b4b3b4d7d5c4d5d8d5b4b7d5g2b7a8g2h2a8c8h2f2e1f2
# Old ...f6 descendants cannot prove a different Black choice.
gzip -dc "$p/../support.tsv.gz" | awk -v h="$pivot" '!index($1,h)' >base
gzip -dc "$p/trees.tsv.gz" >extra
[[ $(wc -l <base) == 17 && $(wc -l <extra) == 12 ]]
cat base extra |sort >trees
"$bin/check" <trees >signs
"$bin/bits" <trees |cmp - signs
awk 'NF!=3||$2!=1||$3<1||seen[$1]++{exit 1}{n+=$3}
     END{if(NR!=29||n!=246785)exit 1}' signs

# This particular spine has no promotions. Check every connecting edge against
# regenerated moves. Only an independently checked Black win may end a side line.
sort -cu "$p/open.keys"
awk -v root="$root" '
    NF!=1 || index($1,root)!=1 || index($1,prev)==1 && NR>1 ||
    $1!~/^x([a-h][1-8][a-h][1-8])+$/ {exit 1}
    {k=prev=$1; while(k!=root){a=substr(k,1,length(k)-4);print a,k;k=a}}
    END{if(NR!=5)exit 1}' "$p/open.keys" |sort -u >edges
cut -d' ' -f1 edges |sort -u |"$bin/check" --positions >positions
"$bin/expand" <positions >legal
awk '
    FILENAME=="positions"{side[$1]=$3;next}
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
    }' positions edges legal |sort >needed
cut -f1 signs |sort |cmp - needed

"$bin/check" --positions <"$p/open.keys" >boards
awk -F '\t' 'NF!=2||$2!~/ b /||seen[$2]++{exit 1} END{if(NR!=5)exit 1}' boards
JOIN_SELECT=1 "$bin/join" "$root" "$p/open.keys" trees dag >gaps.tsv
awk -F '\t' 'NF!=3||$2!="missing"{exit 1}{print $1 "\t" $3}' gaps.tsv |sort |cmp - boards
"$bin/join" --safe <gaps.tsv |sort -u >next.keys
cmp next.keys "$p/open.keys"
echo "Alternate 8...g5 strategy, 29 checked Black wins, 246785 nodes. 2.Qb3 unresolved, 5 histories on 5 boards."

# Adversarial continuation below the fourth gap. Never feed these White wins
# into the Black evidence file. Count all legal replies, including open ones.
traproot=$(sed -n '4p' "$p/open.keys")g8e7f1h3
echo "$traproot" |"$bin/check" --positions |"$bin/expand" |cut -f1 |sort >legal.white-test
gzip -dc "$p/white.tsv.gz" >white
"$bin/check" <white >white.signs
"$bin/bits" <white |cmp - white.signs
awk 'NF!=3||$2!=1||$3<1||seen[$1]++{exit 1}{n+=$3}
     END{if(NR!=13||n!=189746)exit 1}' white.signs
[[ $(wc -l <"$p/white-open.keys") == 2 ]]
{ cut -f1 white.signs; cat "$p/white-open.keys"; } |sort |cmp - legal.white-test
echo "White wins against 13/15 replies to 12.Bxh3. Remaining Black defenses are 12...Ng6 and 12...g4."
