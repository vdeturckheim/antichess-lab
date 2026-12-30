#!/usr/bin/env bash
# Replay only. No search, live databases, or tablebases.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../..")}
repo=$(realpath "$week/../../..")
archive=${ARCHIVE:-$repo/bench/frontier/results}
control=${CONTROL:-$week/alternatives/control}
cal=${CALIBRATION:-$week/calibration-comparison}
tools=$(realpath "$1")
mkdir -- "$2"
cd "$2"
c++ -O3 -std=c++23 -I"$repo" "$d/scan.cpp" -o scan
c++ -O3 -std=c++23 "$repo/bench/frontier/expand.cpp" -o expand
# Select only the archived strategies referenced by this experiment.
mkdir donors
for r in children residual2 third;do
    tar --warning=no-unknown-keyword --skip-old-files -xzf "$archive/$r/proofs.tar.gz" -C donors
done
{
  while IFS= read -r f;do
    [[ "$f" =~ ^[a-h1-8]+\.json$ ]]
    printf 'x%s\t' "${f%.json}"
    tr -d '\n' <"donors/$f"
    echo
  done <"$d/archive.files"
  gzip -dc "$control"/{0,1,2,3}/proofs.tsv.gz | awk -F'\t' '$1~/^xe2e3(b8c6|g7g5)c2c4$/'
  zstd -dc "$cal/deep/extension/responses/rank2/trees.zst" |awk -F'\t' '$1=="xh2h3g8h6c2c4"'
} >sources
dual() {
    "$tools/check" <"$1" >"$1.sign"
    "$tools/bits" <"$1" |cmp - "$1.sign"
}
dual sources
[[ $(wc -l <sources.sign) == 26 ]]
./scan <sources >rows
cut -f1,6 rows >trees
dual trees
awk -F'\t' '!($3 in witness) {witness[$3]=$6;print $3"\t"$6} witness[$3]!=$6{exit 1}' rows >subtrees
dual subtrees
# Demand identical signs and checked node counts at both histories.
awk -F'\t' 'NR==FNR{s[$1]=$2"\t"$3;next} !($3 in s){exit 1}{print $1"\t"s[$3]}' subtrees.sign rows |cmp - trees.sign
paste <(cut -f1-5 rows) <(cut -f2,3 trees.sign) >ledger.tsv
printf '%s\n' xc2c4g7g6g2g4 xc2c4g8h6g2g3 |"$tools/check" --positions |./expand|cut -f1|sort >legal
# Both parents have Black to move. A White win at one of these children
# requires a positive side-to-move sign. Do not count deeper descendants.
awk -F'\t' '$2==1 && length($1)==17 && $1~/^xc2c4(g7g6g2g4|g8h6g2g3)/{print $1}' trees.sign >covered
comm -23 legal covered >open
comm -13 legal covered >unexpected
[[ ! -s unexpected ]]
for p in xc2c4g7g6g2g4 xc2c4g8h6g2g3;do
    printf '%s: %s/%s verified White wins\n' "$p" "$(grep -c "^$p" covered)" "$(grep -c "^$p" legal)"
done
awk -F'\t' '{s+=$3} END{print NR" destination histories, "s" expanded nodes"}' trees.sign
cmp "$d/ledger.tsv" ledger.tsv
cmp "$d/open" open
# A malformed donor must not leave a partial output even after good rows.
{ cat sources; printf 'xc2c5\t{}\n'; } >bad
if ./scan <bad >rejected 2>negative.log || [[ -s rejected ]];then
    echo 'malformed donor leaked through' >&2
    exit 1
fi
grep -q 'illegal or truncated prefix move' negative.log
# A tighter second cut catches two-step pawn pushes played as single steps.
./scan open 3 <sources >tempo.rows
cut -f1,6 tempo.rows >tempo
dual tempo
awk -F'\t' 'NR==FNR{s[$1]=$2"\t"$3;next} !($3 in s){exit 1}{print $1"\t"s[$3]}' subtrees.sign tempo.rows |cmp - tempo.sign
paste <(cut -f1-5 tempo.rows) <(cut -f2,3 tempo.sign) >tempo.tsv
cmp "$d/tempo.tsv" tempo.tsv
# No promotions are possible at this depth. Require every parent.
awk -F'\t' 'length($1)!=29||$2!=-1{exit 1}{print substr($1,1,25)}' tempo.sign >parents
combine=$tools/combine
if [[ ! -x "$combine" ]];then combine=$tools/jobs/combine;fi
"$combine" parents tempo >joined
dual joined
awk -F'\t' '$2!=1{exit 1}{print $1}' joined.sign |cmp - parents
cat joined.sign
