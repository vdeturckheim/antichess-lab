#!/usr/bin/env bash
# Rebuild the 1...Nc6 coverage at identical full histories, including
# the two oversized certificates missed by the first run.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
cd "$t"
check(){
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1" |cmp - "$1.signs"
}
echo xc2c4b8c6 |"$w/check" --positions|"$w/expand" |cut -f1|sort >legal
test "$(wc -l <legal)" == 22
for d in "$p"/data/{A,B,C,D};do
    (cd "$d/opening";sha256sum -c --quiet --strict SHA256SUMS)
    (cd "$d/knight";sha256sum -c --quiet --strict SHA256SUMS)
    (cd "$d/knight/retry";sha256sum -c --quiet --strict SHA256SUMS)
    gzip -dc "$d/opening/cpu.gz"|awk '/^xc2c4b8c6/{print}' >>first
    gzip -dc "$d/knight/third.gz" >>third
    awk '$2!=0{exit 1}{print $1}' "$d/knight/retry/cpu.metrics" >>retry
    awk '$5!=0{exit 1}{print $1}' "$d/knight/retry/cuda.scores" >>retry.cuda
    awk '$7=="risk"{print $1,$5}' "$d/knight/retry/cpu.metrics" >>risk
done
check first
gzip -dc "$p/data/B/knight/large.gz" >large
check large
awk '$2!=1{exit 1}{print $1,$5}' "$p/data/B/knight/large.metrics"|cmp - risk
awk '{print $1}' risk|cmp - <(cut -f1 large.signs|sort)
(cd "$p/a3";sha256sum -c --quiet --strict SHA256SUMS)
cat first large >prior
cat prior >complete
gzip -dc "$p/a3/proof.gz" >>complete
check complete
awk '$2!=1{exit 1}{n+=$3}END{if(NR!=15)exit 1;print NR,"Black wins,",n,"nodes"}' complete.signs
cut -f1 first.signs|sort >old
comm -23 legal old >open
sort retry|cmp - open
sort retry.cuda|cmp - open
cut -f1 prior|sort >covered
test -z "$(comm -13 legal covered)"
comm -23 legal covered >unresolved
for profile in 14 13 8;do
    awk '$2!=0{exit 1}{print $1}' "$p"/data/*/knight/"$profile.metrics"|sort|cmp - unresolved
done
"$w/edges" <open >queries
cat "$p"/data/*/knight/scores.tsv >scores
cut -f1 scores|sort >q
cut -f1 queries|sort|cmp - q
check third
awk '$5{print $1,$5}' scores|sort >expected
awk '{print $1,$2}' third.signs|sort|cmp - expected
awk -f "$p/../singles/groups.awk" third.signs scores edges.tsv >groups
cut -f2 groups|sort -u >parents
"$w/combine" parents third >responses
check responses
awk '$2!=1{exit 1}END{print NR,"refutations at move three"}' responses.signs
cut -f1 complete.signs|sort >covered
test -z "$(comm -13 legal covered)"
comm -23 legal covered >unresolved
awk 'END{print NR,"unresolved White moves"}' unresolved
cat unresolved
if [[ $# == 2 ]];then
    # The caller passes a new absolute output path for the reviewed bundle.
    [[ $2 == /* && ! -e $2 ]]
    gzip -nc complete >"$2"
fi
