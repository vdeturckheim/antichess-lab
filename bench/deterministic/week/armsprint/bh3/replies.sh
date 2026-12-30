#!/usr/bin/env bash
# Run after replay.sh using its output directory.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: bash replies.sh WEEK_BIN REPLAY_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
cd "$2"
cmp "$d/residual" residual
mkdir replies
cd replies
awk 'NR==1{print $1}' ../residual >parent
"$w/edges" <parent >generated
cut -f2 edges.tsv |sort -u >all
zstd -qdc "$d/replies.zst" | ../trees decode >proofs.tsv
"$w/check" <proofs.tsv >sign
"$w/bits" <proofs.tsv |cmp - sign
awk '$2!=1{exit 1}{print $1}END{if(NR!=13)exit 1}' sign |sort -u >won
[[ $(wc -l <all) == 15 && $(wc -l <won) == 13 ]]
comm -13 all won >excess
[[ ! -s excess ]]
comm -23 all won |cmp - "$d/survivors"
echo 'PASS 13 White wins after 15.Nb5, leaving ...Rd8 and ...Kd7'

# A second Black strategy after 14.Na3, before the h-pawn advance.
awk 'NR==1{print substr($1,1,length($1)-8)}' ../residual >before
"$w/edges" <before >alternate
awk '$2~/d6d5$/{print $3}' edges.tsv |sort -u >d5legal
zstd -qdc "$d/d5.zst" |../trees decode >d5.tsv
"$w/check" <d5.tsv >d5.sign
"$w/bits" <d5.tsv |cmp - d5.sign
awk '$2!=1{exit 1}{s+=$3;print $1}END{if(NR!=18||s!=114514)exit 1}' d5.sign |sort -u >d5won
[[ $(wc -l <d5legal) == 20 && $(wc -l <d5won) == 18 ]]
comm -13 d5legal d5won >excess
[[ ! -s excess ]]
comm -23 d5legal d5won |cmp - "$d/d5-open"
echo 'PASS 18 Black wins under 14...d5, leaving 15.e4 and 15.Nb5'
