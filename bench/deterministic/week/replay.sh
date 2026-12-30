#!/usr/bin/env bash
# All public opening evidence, from an empty directory and an empty index.
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$p/../../.." && pwd)
w=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
gzip -dc "$root"/proving-c4/d6/{A,B,C,D,holes-A,holes-D,na3-e5,a4-bg4,na3-qd7,three-replies}.tsv.gz \
    "$root/bench/cluster/critical/leverage/round2/proofs.tsv.gz" >replies
gzip -dc "$p/shortcut/ordinary.tsv.gz" |
    sed -e p -e 's/^xc2c4b7b5c4b5d7d6a2a3a7a6/xc2c4b7b5c4b5d7d6a2a3a7a5/' >>replies
"$w/check" <replies >signs
"$w/bits" <replies |cmp - signs
awk '$2!=1 || length($1)!=25{exit 1}{n+=$3}
     END{if(NR!=112 || n!=1272193)exit 1;print NR,"verified White wins",n,"expanded nodes"}' signs
"$w/book" pool.db add <replies
gzip -dc "$p/shortcut/automatic/short.tsv.gz" |
    sed -e 'h;s/^xc2c4b7b5c4b5d7d6a2a3a7a6/xc2c4b7b5c4b5d7d6a2a3a7a5/;p;g' >shorter
for verifier in check bits;do
    "$w/$verifier" <shorter |cmp - "$p/shortcut/automatic/pair"
done
"$w/book" pool.db add <shorter
cut -f1 shorter |"$w/book" pool.db probe |cmp - shorter
gzip -dc "$p/results/na3-nf6.tsv.gz" >alternative
"$w/check" <alternative >alternative.sign
"$w/bits" <alternative |cmp - alternative.sign
printf 'xc2c4b7b5c4b5d7d6b1a3g8f6\t1\t4888\n' |cmp - alternative.sign
"$w/book" pool.db add <alternative
bash "$p/census.sh" "$w"
(cd census/latest && sha256sum --quiet --strict -c SHA256SUMS)
awk '$2==1 && length($1)==25{n++;sum+=$3}
     END{if(n!=112 || sum!=1239824)exit 1;print n,"after minimization",sum,"expanded nodes"}' census/latest/signs
cmp "$p/results/coverage.tsv" census/latest/coverage.tsv
cmp "$p/results/roots.tsv" census/latest/roots.tsv
cut -d' ' -f2- census/latest/counts |cmp - <(cut -d' ' -f2- "$p/results/counts")
test ! -e census/latest/SOLVED
test ! -e census/latest/REFUTED
printf '%s\n' xc2c4b7b5c4b5d7d6b5b6 >seed
bash "$p/attach.sh" "$w"
"$w/book" pool.db check
echo 'PASS opening census and one-gap restart'
