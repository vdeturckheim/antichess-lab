#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
repo=$(cd "$(dirname "$0")/../../../.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cd "$scratch"
critical=bench/cluster/critical
for src in "$critical"/{priority48/rank,close} bench/c4gpu/early/lift tests/replay bench/frontier/expand;do
    "${CXX:-g++}" -std=c++20 -O3 -I"$repo" "$repo/$src.cpp" -o "${src##*/}"
done
mkdir trees
touch tried
printf 'x\t8/8/8/8/8/1rr5/1K6/8 w - - 0 1\n' >seed
./lift trees a seed <seed
TACTICAL=1 ./close a/status.tsv a/children.tsv 1 >top
cut -f1 top >tried
./rank a/status.tsv a/children.tsv tried 1 0 >fresh
test "$(cut -f1 fresh)" != "$(cat tried)"
cat top fresh | sort | cmp - <(sort a/children.tsv)
: >tried
cat seed <(grep '^xb2b3' a/children.tsv) >all
./lift trees b seed <all
rc=0
TACTICAL=1 ./close b/status.tsv b/children.tsv 1 >old || rc=$?
[[ $rc == 4 && ! -s old ]]
./rank b/status.tsv b/children.tsv tried 384 48 >local
test "$(cut -f1 local)" = xb2c3
printf 'xb2c3\t{"outcome":"loss","children":[{"move":"b3c3","proof":{"outcome":"win","children":[]}}]}\n' >trees/certificates.tsv
cat all local | ./lift trees c seed
./replay "$(cut -f2 seed)" c/x.json | grep -Fx win,3

# Freeze unique roots without reading any certificates. Synthetic IDs isolate
# roots and make every first move start at the same byte offset.
zcat "$repo/$critical/unseen.tsv.gz" |
awk -F'\t' '!seen[$4]++{n=NR;k="";for(i=0;i<4;i++){k=substr("abcdefgh",1+n%8,1) k;n=int(n/8)}
 print "x" k "\t" $4 "\t" $1 "\t" $2 "\t" $3}' >roots
cut -f1,2 roots >seeds
./expand <seeds >edges
mkdir closed
./lift closed full seeds <seeds
TACTICAL=1 ./close full/status.tsv full/children.tsv 384 >reference
./rank full/status.tsv full/children.tsv tried 384 0 >control
cmp reference control
cut -f1 reference >history
./rank full/status.tsv full/children.tsv history 384 0 >fresh
test "$(wc -l <fresh)" -eq 384
awk 'FILENAME==ARGV[1]{a[$1]=1;next} $1 in a{exit 1}' history fresh
mkdir empty
awk '!a[substr($1,1,5)]++' edges >first
cat seeds first | ./lift empty graph seeds
awk 'length($1)<=10' graph/children.tsv >immediate
rc=0
TACTICAL=1 ./close graph/status.tsv immediate 384 >excluded || rc=$?
[[ $rc == 4 && ! -s excluded ]]
./rank graph/status.tsv immediate tried 384 48 >chosen
tac immediate >reverse
./rank graph/status.tsv reverse tried 384 48 >again
cmp chosen again
awk -F'\t' 'a[$2]++ || b[substr($1,1,5)]++ {exit 1} END{if(NR>48)exit 1}' chosen
# Now expose archived single-move witnesses. Ignore other moves as unlabelled.
zcat "$repo/$critical/unseen-proofs.tsv.gz" >proofs
awk -F'\t' 'FILENAME=="roots"{id[$3,$4,$5]=$1;next}
 FILENAME=="chosen"{active[$1]=1;next}
 $4~/^[{]"outcome":"win","children":\[\{"move":/{
   split($4,s,"\"");k=id[$1,$2,$3] s[10];p=index($4,",\"proof\":")+9
   if(k in active)print k "\t" substr($4,p,length($4)-p-2)
 }' roots chosen proofs >empty/certificates.tsv
cat seeds first chosen | ./lift empty check seeds
awk -F'\t' 'FILENAME=="seeds"{fen[$1]=$2;next} ($1 in fen)&&$2==1{print fen[$1] "\t" $6}' seeds check/status.tsv >joined
while IFS=$'\t' read -r fen file; do ./replay "$fen" "$file"; done <joined >verified
test -s verified
wc -l seeds immediate chosen empty/certificates.tsv verified
