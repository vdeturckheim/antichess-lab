#!/usr/bin/env bash
# Replay five disjoint snapshots and regenerate the full promotion set.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
repo=$(cd "$p/../../../../.." && pwd)
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
gzip -dc "$p"/{line,extension,closed,further,ne4}.tsv.gz >proofs
"$b/check" <proofs >verified
"${CXX:-g++}" -O3 -std=c++20 -I"$repo" "$repo/bench/cluster/critical/campaign/audit.cpp" -o audit
./audit <proofs |cmp - verified
awk '{if(seen[$1]++)exit 1;s+=$3}END{if(NR!=874||s!=1123157)exit 1}' verified
echo xc2c4b7b5c4b5d7d6d1c2c8b7c2h7h8h7f2f3h7h2h1h2b7f3e2f3b8c6b5c6d8c8h2h6g8h6g2g4c8g4f3g4h6g4e1f2g4f2f1d3f2d3 >root
"$b/frontier" root >all
awk -F'\t' 'NR==FNR{v[$1]=$2;next}
    length($1)==109{n++;if(v[$1]==1)wins++;else print substr($1,106)}
    END{if(n!=9||wins!=8)exit 1}' verified all |grep -x b2b3
echo "xc2c4b7b5c4b5d7d6d1c2c8b7c2h7h8h7f2f3h7h2h1h2b7f3e2f3b8c6b5c6d8c8h2h6g8h6g2g4c8g4f3g4h6g4e1f2g4f2f1d3f2d3b2b3" >last
"$b/frontier" last proofs >todo
awk -F'\t' '$4!=8 || $5!=2{exit 1}{print substr($1,114)}' todo |sort |cmp - <(printf 'a2a3\na2a4\n')
cut -c1-189 "$p/../promotions/keys" |sort -u >promo-root
[[ $(wc -l <promo-root) == 1 ]]
"$b/frontier" promo-root |awk -F'\t' 'length($1)>194{print $1}' |sort |cmp - "$p/../promotions/keys"
awk 'NR==FNR{a[$1];next} $1 in a{print $1"\t"$2}' "$p/../promotions/keys" verified |sort |cmp - "$p/../promotions/signs.tsv"
cut -f1 todo >pawn
"$b/frontier" pawn proofs |awk -F'\t' '{print substr($1,114),$4,$5}' |sort |cmp - <(
    printf 'a2a3c1b3b1c3 6 2\na2a3c1b3g1e2 6 2\na2a4c1b3b1a3 9 1\n'
)
printf '%sb2b3d3c1a2a3c1b3b1c3b3a1g1e2f7f5c3e4\n' "$(cat root)" >ne4
"$b/frontier" ne4 proofs |awk -F'\t' '$4!=5||$5!=4{exit 1}{print substr($1,146)}' |sort |cmp - <(
    printf 'a3a4\nd2d3\nd2d4\ne2c1\n'
)
gzip -dc "$p/a3.tsv.gz" >a3
"$b/check" <a3 >a3.sign
./audit <a3 |cmp - a3.sign
printf '%sd3c1a2a3\t1\t154742\n' "$(cat last)" |cmp - a3.sign
echo PASS
