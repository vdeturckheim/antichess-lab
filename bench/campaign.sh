#!/usr/bin/env bash
# Run from the root. Re-running a stage skips completed cases.
set -eu
ulimit -c 0
export OMP_NUM_THREADS=20
out=${OUT:-build/campaign}
mkdir -p "$out"
stage=$1
case "$stage" in
  control) modes=(cpu negamax128 counter128 shared128 even128 queueReserve192) ;;
  offers) modes=(cpu cpuOffers scoutMin128 scoutOfferMin128 scoutOfferSkipMin128) ;;
  adaptive) modes=(cpu scoutMin128 scoutSkipMin128 scoutMinWide128 scoutSkipMinWide128 scoutMinTight128 scoutSkipMinTight128 scoutMinFast128 scoutSkipMinFast128 scoutMinEarly128) ;;
  ideas) modes=(cpu negamax128 estimate128 opening128 early128 mid128 mix128) ;;
  scout) modes=(cpu scoutCpu128 scoutSkip128 scoutRandom128 scoutHard128 scout128 scoutMin128 scoutRatio128 scoutDeep128 scoutTight128 scoutWide128 scoutEarly128 scoutCounter128) ;;
  geometry) modes=(cpu negamax32 negamax64 negamax96 negamax192 negamax256 early64 early96 early192 counter64 counter96) ;;
  queue) modes=(cpu queue64 queue96 queue128 queue192 queuePush96 queuePush192 queueReserve96 queueReserve192 even128 odd128) ;;
  *) exit 2 ;;
esac
for seed in ${SEEDS:-101 202 303 404 505 606 707 808 909 1010 1111 1212}; do
  build/replies "$seed" >"$out/$seed.tsv"
  for budget in ${BUDGETS:-500000 1000000 2000000 4000000}; do
    f="$out/$stage-$seed-$budget.csv"
    if test -s "$f";then continue;fi
    echo "$(date -u +%FT%TZ) $f"
    timeout 600 "${ENGINE:-build/$stage}" "$budget" 3 "${modes[@]}" <"$out/$seed.tsv" >"$f.part"
    awk -F, -v modes="${#modes[@]}" 'NR==1{next}
      length($9)!=400 || $6<=0 {exit 1}
      { s=$9; if(gsub(/[WL]/,"",s)!=$5)exit 1 }
      END{if(NR!=1+4*modes)exit 1}' "$f.part"
    mv "$f.part" "$f"
  done
done
echo "$(date -u +%FT%TZ) finished $stage"
