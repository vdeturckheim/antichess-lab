#!/usr/bin/env bash
# Isolate the pool index change from TT addressing and move permutation.
set -euo pipefail
export LC_ALL=C s=proving-c4/rc1 d=${OUT:-build/rc1-index}
mkdir -p "$d"
src=bench/hard-search
cp "$src"/{fuse.cpp,discount.cpp,seed.hpp} "$d/"
cat >"$d/address.hpp" <<'CPP'
inline Id poolAddress(const Board &b, Id bits) {
  Bits k = (b.side[0] * 0xd1342543de82ef95ULL) ^
           (b.side[1] * 0x9e3779b97f4a7c15ULL) ^
           (Bits(b.ep + 1) * 0xa207c5197ad8c733ULL);
  for (int i = 1; i <= 6; i++)
    k = (k ^ b.pieces[i]) * 0x517cc1b727220a95ULL;
  return (k >> (64 - bits)) ^ unsigned(b.turn);
}
CPP
sed -i '/^struct View/i #include "address.hpp"' "$d/seed.hpp"
sed -i 's/table\[address(/table[poolAddress(/;s/444e3031/444e3032/' "$d/seed.hpp"
sed -i 's/graft::address/graft::poolAddress/' "$d/fuse.cpp"
for file in fuse discount;do
  "${CXX:-c++}" -O3 -std=c++23 "${ARCH_FLAGS:--mcpu=native}" -I"$src" \
    -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE -DANTICHESS_MIXED_TT \
    "$d/$file.cpp" -o "$d/$file"
done
"$d/discount" --test
"${CXX:-c++}" -O3 -std=c++23 "$src/check-dag.cpp" -o "$d/check"
if [[ ${BUILD_ONLY:-0} == 1 ]];then exit 0;fi
tar xzf "$s/seed.tar.gz" -C "$d"
export POOL="$d/index" TARGET_COLOR=black MOVE_ORDER=27 CLOSED_BITS=20 BLACK_DEPTH=21
export RESET_LAYER=1 DISCOUNT=1 REPACK=1 DAG_ONLY=1
sed "s@^@$d/@" "$s/seed.list" | "$d/fuse" 'r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20' 23 "$POOL"
seq 16 | xargs -n1 -P "${WORKERS:-1}" bash -ec '
  fen=$(sed -n "${1}p" "$s/positions.tsv" | cut -f2)
  f=$d/sample-$1
  rm -f "$f.dag"
  begin=$(date +%s%N)
  DAG_OUT="$f.dag" /usr/bin/time -f %M -o "$f.rss" "$d/discount" 65000000 21 6 2 "$f.json" <<<"$fen" >"$f.csv" 2>"$f.log"
  proof=unknown,0,0,0,0,0
  if [[ -s $f.dag ]];then proof=$("$d/check" "$fen" "$f.dag");fi
  end=$(date +%s%N)
  hits=$(sed -n "s/^#imports //p" "$f.log")
  echo "$1,1,0,1,$(cut -d, -f3,4 "$f.csv"),$hits,$((end-begin)),$(cat "$f.rss"),$proof" >"$f.row"
' _
{ head -1 "$s/results.csv";cat "$d"/sample-{1..16}.row; } >"$d/index.csv"
