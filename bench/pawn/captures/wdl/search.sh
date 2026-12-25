#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C DECISIVE=1
r=bench/pawn/captures/wdl
d=build/ternary
export CARGO_TARGET_DIR="$d/target" PAIR_EXTRA="$d/extra"
cargo build --release --locked --manifest-path "$r/../Cargo.toml" --bin pair-prefix --bin search-mixed
(cd "$d/extra"; md5sum --status -c ../../../"$r"/extra.md5)
mkdir -p "$d/dec"
one() {
  local d=build/ternary/dec name=$1${2:-}
  if [[ $# -gt 1 ]];then set -- "$@" "*";fi
  "$CARGO_TARGET_DIR/release/search-mixed" build/cross-check "$@" >"$d/$name.tmp" 2>"$d/$name.log"
  mv "$d/$name.tmp" "$d/$name.csv"
}
export -f one
jobs=${JOBS:-4}
unset PAIR_SUBSET
printf '%s\n' NNNN BBBB KKKK NNNB BBBN NBBK NNBK NBKK NNBB BBKK NNKK KKKN KKKB BBBK NNNK KKKQ KKKR NNNR NNNQ BBBR BBBQ | xargs -n1 -P "$jobs" bash -ec 'one "$1"' _
one BBBN RK
one BBNR K
export PAIR_SUBSET=$r/second.csv
printf '%s\n' 'BBBR NBKRQ' 'BBBQ NBKRQ' 'BBNR NBK' 'BBNQ NBK' 'BBKR NBK' 'BBKQ NBK' 'KKKR NBKRQ' 'KKKQ NBKRQ' | xargs -n2 -P "$jobs" bash -ec 'one "$1" "$2"' _
export PAIR_SUBSET=$r/third.csv
printf '%s\n' 'NNNR NBKRQ' 'NNNQ NBKRQ' 'NNBR NBK' 'NNBQ NBK' 'NNKR NBK' 'NNKQ NBK' 'KKNR NBK' 'KKNQ NBK' 'KKBR NBK' 'KKBQ NBK' 'BNKR NBK' 'BNKQ NBK' | xargs -n2 -P "$jobs" bash -ec 'one "$1" "$2"' _
bash "$r/assemble.sh"
